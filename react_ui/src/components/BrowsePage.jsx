import { useState, useEffect, useCallback, useRef } from 'react'
import { ArrowLeftIcon, PlusIcon, PencilIcon, TrashIcon, SearchIcon, InboxIcon, KebabIcon } from './icons'
import { MarkdownText } from './MarkdownText'
import { NoteListSkeleton } from './Skeleton'
import { ConfirmDialog } from './Dialog'
import { api } from '../api'

/// Browse page — lists all notes in a deck with search, edit, and delete.
/// Each note card shows tags, question, options (correct highlighted),
/// explanation, and FSRS state. Navigated from DeckPreview via Browse button.
export function BrowsePage({ deck, onBack, onAddNote, onEditNote, onDeleteNote }) {
  const [notes, setNotes] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)
  const [query, setQuery] = useState('')
  const [deleteTarget, setDeleteTarget] = useState(null)

  const fetchNotes = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const data = await api.listNotes(deck.id)
      setNotes(data)
    } catch (e) {
      console.error('Failed to load notes:', e)
      setError('Failed to load notes. Is the server running?')
    } finally {
      setLoading(false)
    }
  }, [deck.id])

  useEffect(() => {
    fetchNotes()
  }, [fetchNotes])

  // Filter notes by search query (question, options, tags)
  const filtered = query.trim()
    ? notes.filter((n) => {
        const q = query.toLowerCase()
        return (
          n.question.toLowerCase().includes(q) ||
          n.option1.toLowerCase().includes(q) ||
          n.option2.toLowerCase().includes(q) ||
          n.option3.toLowerCase().includes(q) ||
          n.option4.toLowerCase().includes(q) ||
          (n.tags ?? '').toLowerCase().includes(q)
        )
      })
    : notes

  const handleDelete = (note) => {
    setDeleteTarget(note)
  }

  const confirmDelete = async () => {
    if (!deleteTarget) return
    try {
      await onDeleteNote(deck.id, deleteTarget.id)
      fetchNotes()
    } catch (e) {
      console.error('Failed to delete note:', e)
      setError('Failed to delete note.')
    }
  }

  return (
    <div className="flex flex-col flex-1 min-h-0">
      {/* Header */}
      <div className="flex items-center gap-3 py-5 border-b border-zinc-800/60">
        <button
          type="button"
          onClick={onBack}
          className="w-11 h-11 flex items-center justify-center rounded-lg text-zinc-400 hover:text-white hover:bg-zinc-800/60 transition-colors cursor-pointer shrink-0"
          aria-label="Back"
        >
          <ArrowLeftIcon className="w-5 h-5" />
        </button>
        <div className="flex-1 min-w-0">
          <h1 className="text-xl font-bold tracking-tight text-white truncate">
            Browse
          </h1>
          <p className="text-sm text-zinc-500 truncate">
            {deck.name} · {notes.length} note{notes.length !== 1 ? 's' : ''}
          </p>
        </div>
        <button
          type="button"
          onClick={onAddNote}
          className="flex items-center gap-1.5 px-4 py-2 rounded-lg bg-blue-600 hover:bg-blue-500 active:bg-blue-700 text-white text-sm font-medium transition-colors cursor-pointer shrink-0"
        >
          <PlusIcon className="w-4 h-4" />
          Add
        </button>
      </div>

      {/* Search */}
      <div className="py-4">
        <div className="relative">
          <SearchIcon className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-zinc-500 pointer-events-none" />
          <input
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Search notes..."
            className="w-full bg-zinc-900 border border-zinc-800 rounded-lg pl-10 pr-4 py-2.5 text-sm text-white placeholder-zinc-600 outline-none focus:border-blue-500 focus:ring-1 focus:ring-blue-500 transition-colors"
          />
        </div>
      </div>

      {/* Content */}
      <div className="flex-1 scroll-overlay min-h-0 pb-6">
        {loading ? (
          <NoteListSkeleton count={4} />
        ) : error ? (
          <div className="flex items-center justify-center py-16">
            <p className="text-red-400 text-sm">{error}</p>
          </div>
        ) : filtered.length === 0 ? (
          <div className="flex flex-col items-center justify-center py-16 gap-3">
            <InboxIcon className="w-12 h-12 text-zinc-700" />
            <p className="text-sm text-zinc-500">
              {query ? 'No notes match your search.' : 'No notes yet. Add your first note!'}
            </p>
          </div>
        ) : (
          <div className="flex flex-col gap-3">
            {filtered.map((note) => (
              <NoteCard
                key={note.id}
                note={note}
                onEdit={() => onEditNote(note)}
                onDelete={() => handleDelete(note)}
              />
            ))}
          </div>
        )}
      </div>

      <ConfirmDialog
        open={deleteTarget !== null}
        onClose={() => setDeleteTarget(null)}
        onConfirm={confirmDelete}
        title="Delete Note"
        message={deleteTarget ? `Delete this note?\n\n"${deleteTarget.question.slice(0, 80)}"` : ''}
        confirmLabel="Delete"
        danger
      />
    </div>
  )
}

/// FSRS state badge — New (blue), Learning (amber), Review (emerald).
function StateBadge({ note }) {
  if (note.fsrsLastReview == null) {
    return (
      <span className="px-2 py-0.5 rounded-md bg-blue-950/60 border border-blue-800/40 text-sm text-blue-400 font-medium">
        New
      </span>
    )
  }
  if (note.fsrsState === 1 || note.fsrsState === 3) {
    return (
      <span className="px-2 py-0.5 rounded-md bg-amber-950/60 border border-amber-800/40 text-sm text-amber-400 font-medium">
        Learning
      </span>
    )
  }
  return (
    <span className="px-2 py-0.5 rounded-md bg-emerald-950/60 border border-emerald-800/40 text-sm text-emerald-400 font-medium">
      Review
    </span>
  )
}

function NoteCard({ note, onEdit, onDelete }) {
  const [menuOpen, setMenuOpen] = useState(false)
  const menuRef = useRef(null)
  const options = [note.option1, note.option2, note.option3, note.option4]
  const tags = note.tags ? note.tags.split(',').map((t) => t.trim()).filter(Boolean) : []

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
    <div className="rounded-lg border border-zinc-800 bg-zinc-900/50 px-4 py-3">
      {/* Top row: tags + state badge + kebab menu */}
      <div className="flex items-center gap-2 mb-2">
        <div className="flex flex-wrap gap-1.5 flex-1 min-w-0">
          {tags.map((tag) => (
            <span
              key={tag}
              className="px-2 py-0.5 rounded-md bg-zinc-800/80 border border-zinc-700/50 text-sm text-zinc-400"
            >
              {tag}
            </span>
          ))}
        </div>
        <StateBadge note={note} />
        {/* Kebab menu */}
        <div className="relative shrink-0" ref={menuRef}>
          <button
            type="button"
            onClick={() => setMenuOpen((v) => !v)}
            className="w-8 h-8 flex items-center justify-center rounded-lg text-zinc-500 hover:text-white hover:bg-zinc-800 transition-colors cursor-pointer"
            aria-label="Note options"
          >
            <KebabIcon className="w-4 h-4" />
          </button>
          {menuOpen && (
            <div className="absolute right-0 top-full mt-1 w-36 bg-zinc-900 border border-zinc-800 rounded-lg shadow-xl shadow-black/50 py-1 z-50">
              <button
                type="button"
                onClick={() => { setMenuOpen(false); onEdit() }}
                className="w-full flex items-center gap-2.5 px-4 py-2 text-sm text-left text-zinc-300 hover:bg-zinc-800 hover:text-white transition-colors cursor-pointer"
              >
                <PencilIcon className="w-4 h-4 shrink-0" />
                Edit
              </button>
              <button
                type="button"
                onClick={() => { setMenuOpen(false); onDelete() }}
                className="w-full flex items-center gap-2.5 px-4 py-2 text-sm text-left text-red-400 hover:bg-zinc-800 hover:text-red-300 transition-colors cursor-pointer"
              >
                <TrashIcon className="w-4 h-4 shrink-0" />
                Delete
              </button>
            </div>
          )}
        </div>
      </div>

      {/* Question */}
      <div className="text-base font-medium text-white leading-relaxed mb-2">
        <MarkdownText>{note.question}</MarkdownText>
      </div>

      {/* Options — vertical list, correct one highlighted */}
      <div className="flex flex-col gap-1">
        {options.map((opt, i) => {
          const idx = i + 1
          const isCorrect = note.answer === idx
          return (
            <div
              key={idx}
              className={`flex items-center gap-2 px-3 py-1.5 rounded-md border text-sm ${
                isCorrect
                  ? 'border-emerald-500/50 bg-emerald-950/20 text-emerald-300'
                  : 'border-zinc-800 bg-zinc-950/50 text-zinc-400'
              }`}
            >
              <span
                className={`w-5 h-5 rounded flex items-center justify-center text-xs font-bold shrink-0 ${
                  isCorrect
                    ? 'bg-emerald-500/20 text-emerald-400'
                    : 'bg-zinc-800 text-zinc-500'
                }`}
              >
                {idx}
              </span>
              <span className="flex-1 min-w-0 leading-relaxed">
                <MarkdownText>{opt}</MarkdownText>
              </span>
              {isCorrect && <span className="text-emerald-400 shrink-0">✓</span>}
            </div>
          )
        })}
      </div>

      {/* Explanation */}
      {note.explanation && (
        <div className="mt-2 pt-2 border-t border-zinc-800/60">
          <p className="text-xs text-zinc-600 font-medium uppercase tracking-wider mb-1">
            Explanation
          </p>
          <div className="text-sm text-zinc-500 leading-relaxed">
            <MarkdownText>{note.explanation}</MarkdownText>
          </div>
        </div>
      )}
    </div>
  )
}
