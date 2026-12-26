import { useState, useEffect, useCallback } from 'react'
import { Header } from './components/Header'
import { SearchBar } from './components/SearchBar'
import { AddButton } from './components/AddButton'
import { DeckTable } from './components/DeckTable'
import { AddDeckModal } from './components/AddDeckModal'
import { DeckPreview } from './components/DeckPreview'
import { AddNotePage } from './components/AddNotePage'
import { api } from './api'

function App() {
  const [query, setQuery] = useState('')
  const [decks, setDecks] = useState([])
  const [loading, setLoading] = useState(true)
  const [showAddModal, setShowAddModal] = useState(false)
  const [error, setError] = useState(null)
  const [selectedDeck, setSelectedDeck] = useState(null)
  const [showAddNotePage, setShowAddNotePage] = useState(false)

  // Fetch decks on mount and when query changes
  const fetchDecks = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const data = query.trim()
        ? await api.searchDecks(query.trim())
        : await api.listDecks()

      // Attach stub values for Total/New/Due (real values come later)
      const withStubs = data.map((deck) => ({
        ...deck,
        total: 0,
        newCount: 0,
        due: 0,
      }))
      setDecks(withStubs)
    } catch (e) {
      console.error('Failed to fetch decks:', e)
      setError(
        'Cannot reach server. Make sure dart_server is running on port 8080.',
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

  const handleDeleteDeck = async (deck) => {
    if (!confirm(`Delete "${deck.name}" and all its notes?`)) return
    try {
      await api.deleteDeck(deck.id)
      setSelectedDeck(null)
      setShowAddNotePage(false)
      await fetchDecks()
    } catch (e) {
      console.error('Failed to delete deck:', e)
      setError('Failed to delete deck. Is the server running?')
    }
  }

  const handleRenameDeck = async (deck) => {
    const newName = prompt('Rename deck:', deck.name)
    if (!newName || !newName.trim() || newName.trim() === deck.name) return
    try {
      await api.updateDeck(deck.id, newName.trim())
      if (selectedDeck?.id === deck.id) {
        setSelectedDeck({ ...selectedDeck, name: newName.trim() })
      }
      await fetchDecks()
    } catch (e) {
      console.error('Failed to rename deck:', e)
      setError('Failed to rename deck. Is the server running?')
    }
  }

  const handleSaveNote = async (deckId, note) => {
    try {
      await api.createNote(deckId, note)
    } catch (e) {
      console.error('Failed to add note:', e)
      setError('Failed to add note. Is the server running?')
      throw e
    }
  }

  const dismissError = () => setError(null)

  // Navigate back from add note page to deck preview
  const handleAddNoteBack = () => setShowAddNotePage(false)

  // Navigate from deck preview to add note page
  const handleOpenAddNote = () => setShowAddNotePage(true)

  // Navigate back from deck preview to deck list
  const handleDeckBack = () => {
    setSelectedDeck(null)
    setShowAddNotePage(false)
  }

  return (
    <div className="min-h-screen bg-black text-white flex flex-col items-center">
      <div className="w-full max-w-3xl flex flex-col flex-1 px-4">
        {selectedDeck && showAddNotePage ? (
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
    </div>
  )
}

export default App
