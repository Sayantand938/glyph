import { useState, useRef, useEffect } from 'react'
import { ArrowLeftIcon, KebabIcon, PlusIcon, PencilIcon, TrashIcon } from './icons'

/// Deck preview page — shown when a deck row is clicked.
/// Shows deck name, study buttons with real counts, add note button, and kebab menu.
export function DeckPreview({ deck, onBack, onRename, onDelete, onAddNote, onStudy, onBrowse }) {
  const [menuOpen, setMenuOpen] = useState(false)
  const menuRef = useRef(null)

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
      <div className="flex items-center gap-3 py-5 border-b border-zinc-800/60">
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
                onClick={() => {
                  setMenuOpen(false)
                  onRename(deck)
                }}
                className="w-full flex items-center gap-2.5 px-4 py-2.5 text-sm text-left text-zinc-300 hover:bg-zinc-800 hover:text-white transition-colors cursor-pointer"
              >
                <PencilIcon className="w-4 h-4 shrink-0" />
                Rename deck
              </button>
              <button
                type="button"
                onClick={() => {
                  setMenuOpen(false)
                  onDelete(deck)
                }}
                className="w-full flex items-center gap-2.5 px-4 py-2.5 text-sm text-left text-red-400 hover:bg-zinc-800 hover:text-red-300 transition-colors cursor-pointer"
              >
                <TrashIcon className="w-4 h-4 shrink-0" />
                Delete deck
              </button>
            </div>
          )}
        </div>
      </div>

      {/* Study buttons + Add Note */}
      <div className="flex flex-col items-center justify-center flex-1 gap-4 py-8">
        <div className="grid grid-cols-2 gap-4 w-full max-w-sm">
          <StubButton
            label="Study New"
            sublabel={String(deck.newCount ?? 0)}
            variant="blue"
            onClick={onStudy}
          />
          <StubButton
            label="Study Due"
            sublabel={String(deck.due ?? 0)}
            variant="green"
            onClick={onStudy}
          />
        </div>
        <div className="grid grid-cols-2 gap-4 w-full max-w-sm">
          <StubButton label="Study" variant="zinc" onClick={onStudy} />
          <StubButton label="Browse" variant="zinc" onClick={onBrowse} />
        </div>

        {/* Add Note button — navigates to full page */}
        <button
          type="button"
          onClick={() => onAddNote(deck)}
          className="mt-4 flex items-center gap-2 px-6 py-3 rounded-lg bg-blue-600 hover:bg-blue-500 active:bg-blue-700 text-white text-sm font-medium transition-colors cursor-pointer"
        >
          <PlusIcon className="w-4 h-4" />
          Add Note
        </button>
      </div>
    </div>
  )
}

function StubButton({ label, sublabel, variant, onClick }) {
  const variants = {
    blue: 'bg-blue-600 hover:bg-blue-500 active:bg-blue-700 text-white',
    green: 'bg-emerald-600 hover:bg-emerald-500 active:bg-emerald-700 text-white',
    zinc: 'bg-zinc-800 hover:bg-zinc-700 active:bg-zinc-600 text-zinc-200',
  }

  return (
    <button
      type="button"
      onClick={onClick}
      className={`flex flex-col items-center justify-center gap-1 px-6 py-5 rounded-lg font-medium transition-colors cursor-pointer ${variants[variant]}`}
    >
      <span className="text-sm">{label}</span>
      {sublabel && <span className="text-xs opacity-70">{sublabel}</span>}
    </button>
  )
}
