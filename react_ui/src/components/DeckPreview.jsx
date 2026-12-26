import { useState, useRef, useEffect, useCallback } from 'react'
import { ArrowLeftIcon, KebabIcon, PlusIcon, PencilIcon, TrashIcon, ZapIcon, ClockIcon, ListIcon, DownloadIcon, UploadIcon } from './icons'
import { DeckPreviewSkeleton } from './Skeleton'
import { useTheme } from '../ThemeContext'
import { api } from '../api'

/// Returns the card class for the active theme.
/// Liquid glass uses the CSS class; default uses Tailwind elevated style.
/// Neo-brutalism uses thick borders + hard shadows.
function cardClass(theme, variant = '') {
  if (theme === 'liquid-glass') return `liquid-glass ${variant}`
  if (theme === 'neo-brutalism') {
    const nbVariants = {
      'liquid-glass-blue': 'nb-card-cyan',
      'liquid-glass-amber': 'nb-card-yellow',
      'liquid-glass-emerald': 'nb-card-lime',
      '': '',
    }
    return `nb-card ${nbVariants[variant] || ''}`.trim()
  }
  return 'rounded-lg bg-zinc-900 shadow-lg shadow-black/50'
}

/// Deck preview page — deck info screen with stats, actions, and charts.
/// Layout: stat cards → action buttons → charts (state donut, reviews bar, due forecast).
/// Kebab menu: rename, export JSON, import JSON (dedupe), delete.
export function DeckPreview({ deck, onBack, onRename, onDelete, onAddNote, onStudy, onBrowse, onImportComplete }) {
  const [menuOpen, setMenuOpen] = useState(false)
  const [stats, setStats] = useState(null)
  const [statsLoading, setStatsLoading] = useState(true)
  const [importResult, setImportResult] = useState(null)
  const menuRef = useRef(null)
  const fileInputRef = useRef(null)

  const fetchStats = useCallback(async () => {
    try {
      const data = await api.getDeckStats(deck.id)
      setStats(data)
    } catch (e) {
      console.error('Failed to load deck stats:', e)
    } finally {
      setStatsLoading(false)
    }
  }, [deck.id])

  useEffect(() => {
    fetchStats()
  }, [fetchStats])

  // ---- Export: download all notes + FSRS state + review logs as JSON ----
  const handleExport = async () => {
    setMenuOpen(false)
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
      const idMap = new Map() // originalId → newId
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
          // Dedupe: map original ID → existing note's ID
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
          // Fetch the newly created note to get its ID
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
        if (newNoteId == null) continue // Skip logs for notes that weren't imported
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

  // Close menu when clicking outside
  useEffect(() => {
    if (!menuOpen) return
    const handler = (e) => {
      if (menuRef.current && !menuRef.current.contains(e.target)) {
        setMenuOpen(false)
      }
    }
    document.addEventListener('mousedown', handler)
    return () => document.removeEventListener('mousedown', handler)
  }, [menuOpen])

  return (
    <div className="flex flex-col flex-1 min-h-0">
      {/* Header: back button + deck name + kebab menu */}
      <div className="flex items-center gap-3 py-5 border-b border-zinc-800/60 shrink-0">
        <button
          type="button"
          onClick={onBack}
          className="w-11 h-11 flex items-center justify-center rounded-lg text-zinc-400 hover:text-white hover:bg-zinc-800/60 transition-colors cursor-pointer shrink-0"
          aria-label="Back"
        >
          <ArrowLeftIcon className="w-5 h-5" />
        </button>
        <h1 className="text-xl font-bold tracking-tight text-white truncate flex-1">
          {deck.name}
        </h1>

        {/* Kebab menu */}
        <div className="relative" ref={menuRef}>
          <button
            type="button"
            onClick={() => setMenuOpen((v) => !v)}
            className="w-11 h-11 flex items-center justify-center rounded-lg text-zinc-400 hover:text-white hover:bg-zinc-800/60 transition-colors cursor-pointer"
            aria-label="Deck options"
          >
            <KebabIcon className="w-5 h-5" />
          </button>

          {menuOpen && (
            <div className="absolute right-0 top-full mt-1 w-44 bg-zinc-900 border border-zinc-800 rounded-lg shadow-xl shadow-black/50 py-1 z-50">
              <button
                type="button"
                onClick={() => { setMenuOpen(false); onRename(deck) }}
                className="w-full flex items-center gap-2.5 px-4 py-2.5 text-sm text-left text-zinc-300 hover:bg-zinc-800 hover:text-white transition-colors cursor-pointer"
              >
                <PencilIcon className="w-4 h-4 shrink-0" />
                Rename deck
              </button>
              <button
                type="button"
                onClick={handleExport}
                className="w-full flex items-center gap-2.5 px-4 py-2.5 text-sm text-left text-zinc-300 hover:bg-zinc-800 hover:text-white transition-colors cursor-pointer"
              >
                <DownloadIcon className="w-4 h-4 shrink-0" />
                Export JSON
              </button>
              <button
                type="button"
                onClick={() => { setMenuOpen(false); fileInputRef.current?.click() }}
                className="w-full flex items-center gap-2.5 px-4 py-2.5 text-sm text-left text-zinc-300 hover:bg-zinc-800 hover:text-white transition-colors cursor-pointer"
              >
                <UploadIcon className="w-4 h-4 shrink-0" />
                Import JSON
              </button>
              <div className="my-1 border-t border-zinc-800" />
              <button
                type="button"
                onClick={() => { setMenuOpen(false); onDelete(deck) }}
                className="w-full flex items-center gap-2.5 px-4 py-2.5 text-sm text-left text-red-400 hover:bg-zinc-800 hover:text-red-300 transition-colors cursor-pointer"
              >
                <TrashIcon className="w-4 h-4 shrink-0" />
                Delete deck
              </button>
            </div>
          )}
        </div>

        {/* Hidden file input for import */}
        <input
          ref={fileInputRef}
          type="file"
          accept=".json,application/json"
          onChange={handleImportFile}
          className="hidden"
        />
      </div>

      {/* Import result banner */}
      {importResult && (
        <div className={`mx-0 mt-3 flex items-center justify-between gap-3 px-4 py-3 rounded-lg border text-sm ${
          importResult.error
            ? 'bg-red-950/50 border-red-900/50 text-red-400'
            : 'bg-emerald-950/50 border-emerald-900/50 text-emerald-400'
        }`}>
          <span>
            {importResult.error
              ? importResult.error
              : `Imported ${importResult.imported} · Skipped ${importResult.skipped} (dup)${importResult.failed > 0 ? ` · Failed ${importResult.failed}` : ''}${importResult.fsrsRestored > 0 ? ` · FSRS ${importResult.fsrsRestored}` : ''}${importResult.logsImported > 0 ? ` · Logs ${importResult.logsImported}` : ''}`}
          </span>
          <button
            type="button"
            onClick={() => setImportResult(null)}
            className="shrink-0 opacity-60 hover:opacity-100 cursor-pointer"
            aria-label="Dismiss"
          >
            ✕
          </button>
        </div>
      )}

      {/* Scrollable content */}
      <div className="flex-1 scroll-overlay min-h-0 py-6">
        {statsLoading ? (
          <DeckPreviewSkeleton />
        ) : (
          <div className="flex flex-col gap-6">
            {/* Stat cards row */}
            <StatCards stats={stats} />

            {/* Action buttons */}
            <ActionButtons
              onStudyNew={() => onStudy('new')}
              onStudyDue={() => onStudy('due')}
              onBrowse={onBrowse}
              onAddNote={() => onAddNote(deck)}
            />

            {/* Charts section */}
            {stats && <ChartsSection stats={stats} />}
          </div>
        )}
      </div>
    </div>
  )
}

/// Row of stat cards: Total, New, Learning, Due, Review.
function StatCards({ stats }) {
  const theme = useTheme()
  if (!stats) return null

  const cards = [
    { label: 'Total', value: stats.total, color: 'text-zinc-300', glass: '' },
    { label: 'New', value: stats.newCount, color: 'text-blue-400', glass: 'liquid-glass-blue' },
    { label: 'Learning', value: stats.learningCount, color: 'text-amber-400', glass: 'liquid-glass-amber' },
    { label: 'Due', value: stats.dueCount, color: 'text-emerald-400', glass: 'liquid-glass-emerald' },
    { label: 'Mature', value: stats.reviewCount, color: 'text-zinc-400', glass: '' },
  ]

  return (
    <div className="grid grid-cols-5 gap-3">
      {cards.map((card) => (
        <div
          key={card.label}
          className={`${cardClass(theme, card.glass)} flex flex-col items-center gap-1 px-3 py-4`}
        >
          <span className={`text-2xl font-bold tabular-nums ${card.color}`}>
            {card.value}
          </span>
          <span className="text-[10px] text-zinc-500 font-medium uppercase tracking-wider">
            {card.label}
          </span>
        </div>
      ))}
    </div>
  )
}

/// Action buttons: Study New, Study Due, Browse, Add Note.
function ActionButtons({ onStudyNew, onStudyDue, onBrowse, onAddNote }) {
  return (
    <div className="flex flex-col gap-3">
      <div className="grid grid-cols-2 gap-3">
        <ActionButton
          label="Study New"
          variant="blue"
          icon={<ZapIcon className="w-4 h-4" />}
          onClick={onStudyNew}
        />
        <ActionButton
          label="Study Due"
          variant="green"
          icon={<ClockIcon className="w-4 h-4" />}
          onClick={onStudyDue}
        />
      </div>
      <div className="grid grid-cols-2 gap-3">
        <ActionButton
          label="Browse"
          variant="zinc"
          icon={<ListIcon className="w-4 h-4" />}
          onClick={onBrowse}
        />
        <ActionButton
          label="Add Note"
          variant="zinc"
          icon={<PlusIcon className="w-4 h-4" />}
          onClick={onAddNote}
        />
      </div>
    </div>
  )
}

function ActionButton({ label, variant, icon, onClick }) {
  const variants = {
    blue: 'bg-blue-600 hover:bg-blue-500 active:bg-blue-700 text-white',
    green: 'bg-emerald-600 hover:bg-emerald-500 active:bg-emerald-700 text-white',
    zinc: 'bg-zinc-800 hover:bg-zinc-700 active:bg-zinc-600 text-zinc-200',
  }

  return (
    <button
      type="button"
      onClick={onClick}
      className={`flex items-center justify-center gap-2 px-6 py-4 rounded-lg font-medium transition-colors cursor-pointer ${variants[variant]}`}
    >
      {icon}
      <span className="text-sm">{label}</span>
    </button>
  )
}

/// Charts: state donut, reviews bar chart, due forecast bar chart, retention stats.
function ChartsSection({ stats }) {
  return (
    <div className="flex flex-col gap-4">
      {/* Row 1: Donut + retention/stability stats */}
      <div className="grid grid-cols-2 gap-4">
        <StateDonut stats={stats} />
        <RetentionStats stats={stats} />
      </div>

      {/* Row 2: Reviews per day bar chart */}
      <ReviewsBarChart data={stats.reviewsPerDay} />

      {/* Row 3: Due forecast bar chart */}
      <DueForecastChart data={stats.dueForecast} />
    </div>
  )
}

/// Donut chart showing card state distribution (New / Learning / Review).
function StateDonut({ stats }) {
  const theme = useTheme()
  const total = stats.total || 1
  const segments = [
    { label: 'New', value: stats.newCount, color: '#3B82F6' },
    { label: 'Learning', value: stats.learningCount, color: '#FBBF24' },
    { label: 'Mature', value: stats.reviewCount, color: '#10B981' },
  ].filter((s) => s.value > 0)

  const radius = 40
  const circumference = 2 * Math.PI * radius
  let offset = 0

  return (
    <div className={`${cardClass(theme)} px-4 py-4`}>
      <p className="text-xs text-zinc-500 font-medium uppercase tracking-wider mb-3">
        Card States
      </p>
      <div className="flex items-center gap-4">
        <svg width="100" height="100" viewBox="0 0 100 100" className="shrink-0">
          <circle
            cx="50" cy="50" r={radius}
            fill="none" stroke="#27272A" strokeWidth="12"
          />
          {segments.map((seg) => {
            const fraction = seg.value / total
            const dash = fraction * circumference
            const el = (
              <circle
                key={seg.label}
                cx="50" cy="50" r={radius}
                fill="none"
                stroke={seg.color}
                strokeWidth="12"
                strokeDasharray={`${dash} ${circumference - dash}`}
                strokeDashoffset={-offset}
                transform="rotate(-90 50 50)"
              />
            )
            offset += dash
            return el
          })}
          <text
            x="50" y="50"
            textAnchor="middle"
            dominantBaseline="central"
            className="fill-white text-lg font-bold"
          >
            {stats.total}
          </text>
        </svg>
        <div className="flex flex-col gap-1.5">
          {segments.map((seg) => (
            <div key={seg.label} className="flex items-center gap-2">
              <span
                className="w-2.5 h-2.5 rounded-full shrink-0"
                style={{ backgroundColor: seg.color }}
              />
              <span className="text-xs text-zinc-400">
                {seg.label} <span className="text-zinc-300 font-medium tabular-nums">{seg.value}</span>
              </span>
            </div>
          ))}
        </div>
      </div>
    </div>
  )
}

/// Retention rate + avg stability + total reviews stats.
function RetentionStats({ stats }) {
  const theme = useTheme()
  return (
    <div className={`${cardClass(theme)} px-4 py-4`}>
      <p className="text-xs text-zinc-500 font-medium uppercase tracking-wider mb-3">
        Performance
      </p>
      <div className="flex flex-col gap-3">
        <div className="flex items-center justify-between">
          <span className="text-xs text-zinc-400">Retention</span>
          <span className={`text-sm font-bold tabular-nums ${
            stats.retentionRate >= 80 ? 'text-emerald-400'
            : stats.retentionRate >= 60 ? 'text-amber-400'
            : 'text-red-400'
          }`}>
            {stats.retentionRate.toFixed(0)}%
          </span>
        </div>
        {/* Retention progress bar */}
        <div className="h-1.5 rounded-full bg-zinc-800 overflow-hidden">
          <div
            className={`h-full rounded-full transition-all ${
              stats.retentionRate >= 80 ? 'bg-emerald-500'
              : stats.retentionRate >= 60 ? 'bg-amber-500'
              : 'bg-red-500'
            }`}
            style={{ width: `${Math.min(stats.retentionRate, 100)}%` }}
          />
        </div>
        <div className="flex items-center justify-between">
          <span className="text-xs text-zinc-400">Total reviews</span>
          <span className="text-sm font-medium text-zinc-300 tabular-nums">
            {stats.totalReviews}
          </span>
        </div>
        <div className="flex items-center justify-between">
          <span className="text-xs text-zinc-400">Avg stability</span>
          <span className="text-sm font-medium text-zinc-300 tabular-nums">
            {stats.avgStability.toFixed(1)}d
          </span>
        </div>
      </div>
    </div>
  )
}

/// Bar chart: reviews per day (last 14 days).
function ReviewsBarChart({ data }) {
  const theme = useTheme()
  const entries = Object.entries(data || {}).slice(-14)
  const max = Math.max(...entries.map(([, v]) => v), 1)

  return (
    <div className={`${cardClass(theme)} px-4 py-4`}>
      <p className="text-xs text-zinc-500 font-medium uppercase tracking-wider mb-3">
        Reviews · Last 14 days
      </p>
      <div className="flex items-end gap-1 h-24">
        {entries.map(([date, count]) => {
          const day = date.slice(8) // DD part
          const height = max > 0 ? (count / max) * 100 : 0
          return (
            <div key={date} className="flex-1 flex flex-col items-center gap-1 group relative">
              <div
                className="w-full rounded-t-sm bg-blue-500/70 hover:bg-blue-400 transition-colors min-h-[2px]"
                style={{ height: `${Math.max(height, 2)}%` }}
              />
              <span className="text-[9px] text-zinc-600 tabular-nums">
                {day}
              </span>
              {/* Tooltip */}
              <div className="absolute bottom-full mb-1 hidden group-hover:block bg-zinc-800 border border-zinc-700 rounded px-2 py-1 text-[10px] text-zinc-300 whitespace-nowrap z-10">
                {date}: {count} review{count !== 1 ? 's' : ''}
              </div>
            </div>
          )
        })}
      </div>
    </div>
  )
}

/// Bar chart: due forecast (next 7 days).
function DueForecastChart({ data }) {
  const theme = useTheme()
  const entries = Object.entries(data || {})
  const max = Math.max(...entries.map(([, v]) => v), 1)
  const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']

  return (
    <div className={`${cardClass(theme)} px-4 py-4`}>
      <p className="text-xs text-zinc-500 font-medium uppercase tracking-wider mb-3">
        Due Forecast · Next 7 days
      </p>
      <div className="flex items-end gap-2 h-24">
        {entries.map(([date, count]) => {
          const d = new Date(date + 'T00:00:00')
          const dayLabel = dayNames[d.getDay()]
          const height = max > 0 ? (count / max) * 100 : 0
          const isToday = date === entries[0]?.[0]
          return (
            <div key={date} className="flex-1 flex flex-col items-center gap-1 group relative">
              <span className="text-[10px] text-zinc-400 tabular-nums font-medium">
                {count > 0 ? count : ''}
              </span>
              <div
                className={`w-full rounded-t-sm transition-colors min-h-[2px] ${
                  isToday ? 'bg-emerald-500/80' : 'bg-emerald-500/40'
                } group-hover:bg-emerald-400`}
                style={{ height: `${Math.max(height, 2)}%` }}
              />
              <span className={`text-[9px] tabular-nums ${isToday ? 'text-emerald-400 font-medium' : 'text-zinc-600'}`}>
                {dayLabel}
              </span>
            </div>
          )
        })}
      </div>
    </div>
  )
}
