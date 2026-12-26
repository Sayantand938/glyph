import { useState, useEffect, useCallback } from 'react'
import { Header } from './components/Header'
import { SearchBar } from './components/SearchBar'
import { AddButton } from './components/AddButton'
import { DeckTable } from './components/DeckTable'
import { AddDeckModal } from './components/AddDeckModal'
import { DeckPreview } from './components/DeckPreview'
import { AddNotePage } from './components/AddNotePage'
import { StudyPage } from './components/StudyPage'
import { BrowsePage } from './components/BrowsePage'
import { ConfirmDialog, PromptDialog } from './components/Dialog'
import { api } from './api'

function App() {
  const [query, setQuery] = useState('')
  const [decks, setDecks] = useState([])
  const [loading, setLoading] = useState(true)
  const [showAddModal, setShowAddModal] = useState(false)
  const [error, setError] = useState(null)
  const [selectedDeck, setSelectedDeck] = useState(null)
  const [showAddNotePage, setShowAddNotePage] = useState(false)
  const [showStudyPage, setShowStudyPage] = useState(false)
  const [studyFilter, setStudyFilter] = useState('all') // 'all' | 'new' | 'due'
  const [showBrowsePage, setShowBrowsePage] = useState(false)
  const [editingNote, setEditingNote] = useState(null)
  const [editNoteOrigin, setEditNoteOrigin] = useState('study') // 'study' | 'browse'
  const [addNoteOrigin, setAddNoteOrigin] = useState('deck') // 'deck' | 'study' | 'browse'
  const [deleteConfirm, setDeleteConfirm] = useState(null)
  const [renameTarget, setRenameTarget] = useState(null)

  // Fetch decks on mount and when query changes
  const fetchDecks = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const data = query.trim()
        ? await api.searchDecks(query.trim())
        : await api.listDecks()

      // Map API response: noteCount → total, newCount/dueCount from FSRS stats
      const withCounts = data.map((deck) => ({
        ...deck,
        total: deck.noteCount ?? 0,
        newCount: deck.newCount ?? 0,
        due: deck.dueCount ?? 0,
      }))
      setDecks(withCounts)
    } catch (e) {
      console.error('Failed to fetch decks:', e)
      setError(
        'Cannot reach server. Make sure dart_server is running on port 8899.',
      )
      setDecks([])
    } finally {
      setLoading(false)
    }
  }, [query])

  useEffect(() => {
    const timer = setTimeout(fetchDecks, 200) // debounce search
    return () => clearTimeout(timer)
  }, [fetchDecks])

  const handleSaveDeck = async (name) => {
    try {
      await api.createDeck(name)
      await fetchDecks()
    } catch (e) {
      console.error('Failed to save deck:', e)
      setError('Failed to save deck. Is the server running?')
      throw e
    }
  }

  const handleDeleteDeck = (deck) => {
    setDeleteConfirm(deck)
  }

  const confirmDeleteDeck = async () => {
    if (!deleteConfirm) return
    try {
      await api.deleteDeck(deleteConfirm.id)
      setSelectedDeck(null)
      setShowAddNotePage(false)
      setShowStudyPage(false)
      setShowBrowsePage(false)
      setEditingNote(null)
      setAddNoteOrigin('deck')
      setEditNoteOrigin('study')
      await fetchDecks()
    } catch (e) {
      console.error('Failed to delete deck:', e)
      setError('Failed to delete deck. Is the server running?')
    }
  }

  const handleRenameDeck = (deck) => {
    setRenameTarget(deck)
  }

  const confirmRenameDeck = async (newName) => {
    if (!renameTarget) return
    const trimmed = newName.trim()
    if (!trimmed || trimmed === renameTarget.name) return
    try {
      await api.updateDeck(renameTarget.id, trimmed)
      if (selectedDeck?.id === renameTarget.id) {
        setSelectedDeck({ ...selectedDeck, name: trimmed })
      }
      await fetchDecks()
    } catch (e) {
      console.error('Failed to rename deck:', e)
      setError('Failed to rename deck. Is the server running?')
    }
  }

  const handleSaveNote = async (deckId, note, noteId) => {
    try {
      if (noteId) {
        await api.updateNote(deckId, noteId, note)
      } else {
        await api.createNote(deckId, note)
      }
    } catch (e) {
      console.error('Failed to save note:', e)
      setError('Failed to save note. Is the server running?')
      throw e
    }
  }

  const dismissError = () => setError(null)

  // Navigate back from add note page — return to origin (deck preview, study, or browse)
  const handleAddNoteBack = () => {
    setShowAddNotePage(false)
    if (addNoteOrigin === 'study') {
      setShowStudyPage(true)
    } else if (addNoteOrigin === 'browse') {
      setShowBrowsePage(true)
    }
    setAddNoteOrigin('deck')
  }

  // Navigate from deck preview to add note page
  const handleOpenAddNote = () => {
    setAddNoteOrigin('deck')
    setShowAddNotePage(true)
  }

  // Navigate from study page to add note page (via 'a' key)
  const handleAddNoteFromStudy = () => {
    setAddNoteOrigin('study')
    setShowStudyPage(false)
    setShowAddNotePage(true)
  }

  // Navigate from browse page to add note page
  const handleAddNoteFromBrowse = () => {
    setAddNoteOrigin('browse')
    setShowBrowsePage(false)
    setShowAddNotePage(true)
  }

  // Navigate from study page back to home (via 'd' key)
  const handleGoHomeFromStudy = () => {
    handleDeckBack()
  }

  // Navigate from study page to edit note page (via 'e' key)
  const handleEditNote = (note) => {
    setEditNoteOrigin('study')
    setEditingNote(note)
  }

  // Navigate from browse page to edit note page
  const handleEditNoteFromBrowse = (note) => {
    setEditNoteOrigin('browse')
    setEditingNote(note)
  }

  // Navigate back from edit note page to origin (study or browse)
  const handleEditNoteBack = () => {
    setEditingNote(null)
    if (editNoteOrigin === 'browse') {
      setShowBrowsePage(true)
    }
    // study origin: showStudyPage is still true, no action needed
  }

  // Navigate from deck preview to browse page
  const handleOpenBrowse = () => setShowBrowsePage(true)

  // Navigate back from browse page to deck preview
  const handleBrowseBack = () => setShowBrowsePage(false)

  // Delete a note (from browse page)
  const handleDeleteNote = async (deckId, noteId) => {
    await api.deleteNote(deckId, noteId)
  }

  // Navigate from deck preview to study page (filter: 'all' | 'new' | 'due')
  const handleOpenStudy = (filter = 'all') => {
    setStudyFilter(filter)
    setShowStudyPage(true)
  }

  // Navigate back from study page to deck preview
  const handleStudyBack = () => {
    setShowStudyPage(false)
    setEditingNote(null)
    setAddNoteOrigin('deck')
    setEditNoteOrigin('study')
    fetchDecks() // Refresh counts after study session
  }

  // Navigate back from deck preview to deck list
  const handleDeckBack = () => {
    setSelectedDeck(null)
    setShowAddNotePage(false)
    setShowStudyPage(false)
    setShowBrowsePage(false)
    setEditingNote(null)
    setAddNoteOrigin('deck')
    setEditNoteOrigin('study')
  }

  return (
    <div className="h-screen overflow-hidden bg-black text-white flex flex-col items-center relative">
      {/* SVG filter for organic smudge distortion */}
      <svg className="absolute w-0 h-0" aria-hidden="true">
        <defs>
          <filter id="smudge">
            <feTurbulence type="fractalNoise" baseFrequency="0.015" numOctaves="4" seed="7" result="noise" />
            <feDisplacementMap in="SourceGraphic" in2="noise" scale="80" xChannelSelector="R" yChannelSelector="G" />
            <feGaussianBlur stdDeviation="30" />
          </filter>
        </defs>
      </svg>

      {/* Abstract gradient smudges — organic blots for glassmorphism to blur */}
      <div className="fixed inset-0 overflow-hidden pointer-events-none" aria-hidden="true">
        <div className="absolute -top-32 -left-32 w-[28rem] h-[28rem] bg-blue-600/30 animate-orb-1"
          style={{ filter: 'url(#smudge)', borderRadius: '60% 40% 30% 70% / 60% 30% 70% 40%' }} />
        <div className="absolute top-1/3 -right-32 w-[24rem] h-[24rem] bg-purple-600/30 animate-orb-2"
          style={{ filter: 'url(#smudge)', borderRadius: '40% 60% 70% 30% / 50% 60% 30% 60%' }} />
        <div className="absolute -bottom-32 left-1/4 w-[28rem] h-[28rem] bg-emerald-600/20 animate-orb-3"
          style={{ filter: 'url(#smudge)', borderRadius: '70% 30% 50% 50% / 40% 60% 40% 60%' }} />
        <div className="absolute top-1/2 left-1/2 w-[20rem] h-[20rem] bg-amber-600/15 animate-orb-4"
          style={{ filter: 'url(#smudge)', borderRadius: '50% 50% 40% 60% / 60% 40% 60% 50%' }} />
      </div>

      <div className="w-full max-w-3xl flex flex-col flex-1 min-h-0 px-4 relative z-10">
        {selectedDeck && editingNote ? (
          /* Edit Note Page (from study or browse) */
          <AddNotePage
            deck={selectedDeck}
            note={editingNote}
            onBack={handleEditNoteBack}
            onSave={handleSaveNote}
          />
        ) : selectedDeck && showBrowsePage ? (
          /* Browse Page */
          <BrowsePage
            deck={selectedDeck}
            onBack={handleBrowseBack}
            onAddNote={handleAddNoteFromBrowse}
            onEditNote={handleEditNoteFromBrowse}
            onDeleteNote={handleDeleteNote}
          />
        ) : selectedDeck && showStudyPage ? (
          /* Study Page */
          <StudyPage
            deck={selectedDeck}
            filter={studyFilter}
            onBack={handleStudyBack}
            onEditNote={handleEditNote}
            onAddNote={handleAddNoteFromStudy}
            onGoHome={handleGoHomeFromStudy}
          />
        ) : selectedDeck && showAddNotePage ? (
          /* Add Note Page */
          <AddNotePage
            deck={selectedDeck}
            onBack={handleAddNoteBack}
            onSave={handleSaveNote}
          />
        ) : selectedDeck ? (
          /* Deck Preview Page */
          <DeckPreview
            deck={selectedDeck}
            onBack={handleDeckBack}
            onRename={handleRenameDeck}
            onDelete={handleDeleteDeck}
            onAddNote={handleOpenAddNote}
            onStudy={handleOpenStudy}
            onBrowse={handleOpenBrowse}
            onImportComplete={fetchDecks}
          />
        ) : (
          /* Deck List Page */
          <>
            <Header onSettingsClick={() => {}} />

            {/* Error banner */}
            {error && (
              <div className="mt-4 flex items-center justify-between gap-3 px-4 py-3 rounded-lg bg-red-950/50 border border-red-900/50">
                <p className="text-sm text-red-400">{error}</p>
                <button
                  type="button"
                  onClick={dismissError}
                  className="text-red-400 hover:text-red-300 text-sm shrink-0 cursor-pointer"
                  aria-label="Dismiss"
                >
                  ✕
                </button>
              </div>
            )}

            <div className="flex items-center gap-3 py-4">
              <SearchBar value={query} onChange={setQuery} />
              <AddButton onClick={() => setShowAddModal(true)} />
            </div>

            <div className="flex-1 pb-4 flex flex-col min-h-0">
              <DeckTable
                decks={decks}
                loading={loading}
                query={query}
                onDeckClick={setSelectedDeck}
              />
            </div>
          </>
        )}
      </div>

      <AddDeckModal
        open={showAddModal}
        onClose={() => setShowAddModal(false)}
        onSave={handleSaveDeck}
      />

      <ConfirmDialog
        open={deleteConfirm !== null}
        onClose={() => setDeleteConfirm(null)}
        onConfirm={confirmDeleteDeck}
        title="Delete Deck"
        message={deleteConfirm ? `Delete "${deleteConfirm.name}" and all its notes?` : ''}
        confirmLabel="Delete"
        danger
      />

      <PromptDialog
        open={renameTarget !== null}
        onClose={() => setRenameTarget(null)}
        onSubmit={confirmRenameDeck}
        title="Rename Deck"
        initialValue={renameTarget?.name ?? ''}
        placeholder="Deck name..."
        submitLabel="Rename"
      />
    </div>
  )
}

export default App
