import { useState, useRef, useEffect, useCallback } from 'react'
import { ArrowLeftIcon, KebabIcon, PencilIcon, TrashIcon, DownloadIcon, UploadIcon } from './icons'
import { DeckPreviewSkeleton } from './Skeleton'
import { api } from '../api'
import { StatCards } from './deck-preview/StatCards'
import { ActionButtons } from './deck-preview/ActionButtons'
import { ChartsSection } from './deck-preview/ChartsSection'
import { useDeckExport } from './deck-preview/useDeckExport'

/// Deck preview page — deck info screen with stats, actions, and charts.
/// Layout: stat cards → action buttons → charts (state donut, reviews bar, due forecast).
/// Kebab menu: rename, export JSON, import JSON (dedupe), delete.
export function DeckPreview({ deck, onBack, onRename, onDelete, onAddNote, onStudy, onBrowse, onImportComplete }) {
  const [menuOpen, setMenuOpen] = useState(false)
  const [stats, setStats] = useState(null)
  const [statsLoading, setStatsLoading] = useState(true)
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

  const { importResult, handleExport, handleImportFile, dismissImportResult } =
    useDeckExport(deck, onImportComplete, fetchStats)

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
                onClick={() => { setMenuOpen(false); handleExport() }}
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
            onClick={dismissImportResult}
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
            <StatCards stats={stats} />
            <ActionButtons
              onStudyNew={() => onStudy('new')}
              onStudyDue={() => onStudy('due')}
              onBrowse={onBrowse}
              onAddNote={() => onAddNote(deck)}
            />
            {stats && <ChartsSection stats={stats} />}
          </div>
        )}
      </div>
    </div>
  )
}
