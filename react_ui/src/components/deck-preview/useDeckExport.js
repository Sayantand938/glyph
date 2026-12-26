import { useState } from 'react'
import { api } from '../../api'

/// Custom hook for deck export/import functionality.
/// Handles JSON export (notes + FSRS state + review logs) and
/// JSON import (with dedupe by question, ID remapping, FSRS restore).
export function useDeckExport(deck, onImportComplete, fetchStats) {
  const [importResult, setImportResult] = useState(null)

  // ---- Export: download all notes + FSRS state + review logs as JSON ----
  const handleExport = async () => {
    try {
      const [notes, logs] = await Promise.all([
        api.listNotes(deck.id),
        api.listReviewLogs(deck.id),
      ])
      const exportData = {
        deck: deck.name,
        version: 2,
        exportedAt: new Date().toISOString(),
        notes: notes.map((n) => ({
          id: n.id,
          question: n.question,
          option1: n.option1,
          option2: n.option2,
          option3: n.option3,
          option4: n.option4,
          answer: n.answer,
          explanation: n.explanation,
          tags: n.tags,
          fsrsState: n.fsrsState,
          fsrsStep: n.fsrsStep,
          fsrsStability: n.fsrsStability,
          fsrsDifficulty: n.fsrsDifficulty,
          fsrsDue: n.fsrsDue,
          fsrsLastReview: n.fsrsLastReview,
        })),
        reviewLogs: logs.map((log) => ({
          noteId: log.noteId,
          rating: log.rating,
          reviewedAt: log.reviewedAt,
          reviewDurationMs: log.reviewDurationMs,
          stateBefore: log.stateBefore,
          stateAfter: log.stateAfter,
        })),
      }
      const blob = new Blob([JSON.stringify(exportData, null, 2)], {
        type: 'application/json',
      })
      const url = URL.createObjectURL(blob)
      const a = document.createElement('a')
      a.href = url
      a.download = `${deck.name.replace(/[^a-z0-9]/gi, '_').toLowerCase()}.json`
      a.click()
      URL.revokeObjectURL(url)
    } catch (e) {
      console.error('Export failed:', e)
      setImportResult({ error: 'Export failed. Is the server running?' })
    }
  }

  // ---- Import: read JSON, dedupe by question, remap IDs, restore FSRS + logs ----
  const handleImportFile = async (e) => {
    const file = e.target.files?.[0]
    e.target.value = '' // Reset so same file can be selected again
    if (!file) return

    setImportResult(null)
    try {
      const text = await file.text()
      const data = JSON.parse(text)

      // Accept both { notes: [...] } and bare [...] formats
      const notes = Array.isArray(data) ? data : data.notes
      if (!Array.isArray(notes)) {
        throw new Error('Invalid format: expected { notes: [...] } or [...]')
      }
      const reviewLogs = Array.isArray(data.reviewLogs) ? data.reviewLogs : []
      const isV2 = data.version >= 2

      // Fetch existing notes for dedupe
      const existing = await api.listNotes(deck.id)
      const existingByQuestion = new Map(
        existing.map((n) => [n.question.trim().toLowerCase(), n]),
      )

      // Pass 1: Import notes, build { originalId → newId } map
      const idMap = new Map()
      let imported = 0
      let skipped = 0
      let failed = 0

      for (const note of notes) {
        if (
          !note.question ||
          !note.option1 ||
          !note.option2 ||
          !note.option3 ||
          !note.option4 ||
          !note.answer ||
          note.answer < 1 ||
          note.answer > 4
        ) {
          failed++
          continue
        }

        const key = note.question.trim().toLowerCase()
        const originalId = note.id

        if (existingByQuestion.has(key)) {
          const existingNote = existingByQuestion.get(key)
          if (originalId != null) idMap.set(originalId, existingNote.id)
          skipped++
          continue
        }

        try {
          await api.createNote(deck.id, {
            question: note.question,
            option1: note.option1,
            option2: note.option2,
            option3: note.option3,
            option4: note.option4,
            answer: note.answer,
            explanation: note.explanation || null,
            tags: note.tags || null,
          })
          const updated = await api.listNotes(deck.id)
          const created = updated.find((n) => n.question.trim().toLowerCase() === key)
          if (created && originalId != null) {
            idMap.set(originalId, created.id)
            existingByQuestion.set(key, created)
          }
          imported++
        } catch {
          failed++
        }
      }

      // Pass 2: Restore FSRS state (v2 format only)
      let fsrsRestored = 0
      if (isV2) {
        for (const note of notes) {
          const newId = idMap.get(note.id)
          if (newId == null || note.fsrsLastReview == null) continue
          try {
            await api.restoreFsrsState(deck.id, newId, {
              fsrsState: note.fsrsState ?? 1,
              fsrsStep: note.fsrsStep,
              fsrsStability: note.fsrsStability,
              fsrsDifficulty: note.fsrsDifficulty,
              fsrsDue: note.fsrsDue,
              fsrsLastReview: note.fsrsLastReview,
            })
            fsrsRestored++
          } catch (err) {
            console.error(`Failed to restore FSRS for note ${note.id}:`, err)
          }
        }
      }

      // Pass 3: Import review logs with remapped note IDs
      let logsImported = 0
      for (const log of reviewLogs) {
        const newNoteId = idMap.get(log.noteId)
        if (newNoteId == null) continue
        try {
          await api.createReviewLog(deck.id, {
            noteId: newNoteId,
            rating: log.rating,
            reviewedAt: log.reviewedAt,
            reviewDurationMs: log.reviewDurationMs,
            stateBefore: log.stateBefore,
            stateAfter: log.stateAfter,
          })
          logsImported++
        } catch (err) {
          console.error(`Failed to import log for note ${log.noteId}:`, err)
        }
      }

      setImportResult({ imported, skipped, failed, fsrsRestored, logsImported })
      fetchStats()
      if (onImportComplete) onImportComplete()
    } catch (err) {
      console.error('Import failed:', err)
      setImportResult({ error: `Import failed: ${err.message}` })
    }
  }

  const dismissImportResult = () => setImportResult(null)

  return { importResult, handleExport, handleImportFile, dismissImportResult }
}
