import { useState, useEffect, useCallback, useRef } from 'react'
import { ArrowLeftIcon, PencilIcon, TrashIcon, InboxIcon, KebabIcon, EyeIcon } from './icons'
import { MarkdownText } from './MarkdownText'
import { NoteImage } from './NoteImage'
import { NoteListSkeleton } from './Skeleton'
import { ConfirmDialog } from './Dialog'
import { SearchBar } from './SearchBar'
import { AddButton } from './AddButton'
import { api } from '../api'

/// Browse page — lists all notes in a deck with search, edit, and delete.
/// Each note card shows tags, question, options (correct highlighted),
/// explanation, and FSRS state. Navigated from DeckPreview via Browse button.
export function BrowsePage({ deck, onBack, onAddNote, onEditNote, onDeleteNote, onPreviewNote }) {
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
      <div className="flex items-center gap-3 py-5 border-b border-term-faint">
        <button
          type="button"
          onClick={onBack}
          className="icon-btn"
          aria-label="Back"
        >
          <ArrowLeftIcon className="w-5 h-5" />
        </button>
        <div className="flex-1 min-w-0">
          <h1 className="text-xl font-bold tracking-tight text-term-green truncate">
            Browse
          </h1>
          <p className="text-sm text-term-green truncate">
            {deck.name} · {notes.length} note{notes.length !== 1 ? 's' : ''}
          </p>
        </div>
      </div>

      {/* Search + Add */}
      <div className="flex items-center gap-3 py-4">
        <SearchBar value={query} onChange={setQuery} placeholder="Search notes..." />
        <AddButton onClick={onAddNote} />
      </div>

      {/* Content */}
      <div className="flex-1 scroll-overlay min-h-0 pb-6">
        {loading ? (
          <NoteListSkeleton count={4} />
        ) : error ? (
          <div className="flex items-center justify-center py-16">
            <p className="text-term-red text-sm">{error}</p>
          </div>
        ) : filtered.length === 0 ? (
          <div className="flex flex-col items-center justify-center py-16 gap-3">
            <InboxIcon className="w-12 h-12 text-term-dim" />
            <p className="text-sm text-term-green">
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
                onPreview={() => onPreviewNote(note)}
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

/// FSRS state badge — New, Learning, Mature.
/// All states render identically in the terminal theme (bright green
/// uppercase text, transparent bg, dark border) — one .badge class.
function StateBadge({ note }) {
  let label = 'Mature'
  if (note.fsrsLastReview == null) {
    label = 'New'
  } else if (note.fsrsState === 1 || note.fsrsState === 3) {
    label = 'Learning'
  }
  return (
    <span className="badge text-term-green text-sm">
      {label}
    </span>
  )
}

function NoteCard({ note, onEdit, onDelete, onPreview }) {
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
    <div className="card px-4 py-3">
      {/* Top row: tags + state badge + kebab menu */}
      <div className="flex items-center gap-2 mb-2">
        <div className="flex flex-wrap gap-1.5 flex-1 min-w-0">
          {tags.map((tag) => (
            <span
              key={tag}
              className="badge text-term-dim text-sm"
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
            className="icon-btn-sm"
            aria-label="Note options"
          >
            <KebabIcon className="w-4 h-4" />
          </button>
          {menuOpen && (
            <div className="absolute right-0 top-full mt-1 w-36 card py-1 z-50">
              <button
                type="button"
                onClick={() => { setMenuOpen(false); onPreview() }}
                className="btn w-full flex items-center gap-2.5 px-4 py-2 text-sm text-left"
              >
                <EyeIcon className="w-4 h-4 shrink-0" />
                Preview
              </button>
              <button
                type="button"
                onClick={() => { setMenuOpen(false); onEdit() }}
                className="btn w-full flex items-center gap-2.5 px-4 py-2 text-sm text-left"
              >
                <PencilIcon className="w-4 h-4 shrink-0" />
                Edit
              </button>
              <button
                type="button"
                onClick={() => { setMenuOpen(false); onDelete() }}
                className="btn w-full flex items-center gap-2.5 px-4 py-2 text-sm text-left"
              >
                <TrashIcon className="w-4 h-4 shrink-0" />
                Delete
              </button>
            </div>
          )}
        </div>
      </div>

      {/* Question */}
      <div className="text-base font-medium text-term-green leading-relaxed mb-2">
        <MarkdownText>{note.question}</MarkdownText>
      </div>

      {/* Image — shown with the question when the note has one */}
      <NoteImage path={note.imagePath} className="mb-2" />

      {/* Options — vertical list, correct one highlighted */}
      <div className="flex flex-col gap-1">
        {options.map((opt, i) => {
          const idx = i + 1
          const isCorrect = note.answer === idx
          return (
            <div
              key={idx}
              className={`flex items-center gap-2 px-4 py-3 rounded-md text-sm text-term-green ${
                isCorrect
                  ? 'bg-term-green/6 border border-term-green'
                  : 'border border-term-faint'
              }`}
            >
              <span
                className={`w-5 h-5 rounded flex items-center justify-center text-xs font-bold shrink-0 ${
                  isCorrect
                    ? 'bg-term-green text-black'
                    : 'bg-term-surface border border-term-faint text-term-dim'
                }`}
              >
                {idx}
              </span>
              <span className="flex-1 min-w-0 leading-relaxed">
                <MarkdownText>{opt}</MarkdownText>
              </span>
              {isCorrect && <span className="text-term-green shrink-0">✓</span>}
            </div>
          )
        })}
      </div>

      {/* Explanation */}
      {note.explanation && (
        <div className="mt-2 pt-2 border-t border-term-faint">
          <p className="text-xs text-term-dim font-medium uppercase tracking-wider mb-1">
            Explanation
          </p>
          <div className="text-sm text-term-green leading-relaxed">
            <MarkdownText>{note.explanation}</MarkdownText>
          </div>
        </div>
      )}
    </div>
  )
}
