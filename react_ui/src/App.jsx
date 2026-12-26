import { useState, useEffect } from 'react'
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
import { SettingsDialog } from './components/SettingsDialog'
import { ThemeContext } from './ThemeContext'
import { useDecks } from './hooks/useDecks'
import { useNavigation } from './hooks/useNavigation'

function App() {
  const [query, setQuery] = useState('')
  const [showAddModal, setShowAddModal] = useState(false)
  const [deleteConfirm, setDeleteConfirm] = useState(null)
  const [renameTarget, setRenameTarget] = useState(null)
  const [theme, setTheme] = useState(() => localStorage.getItem('glyph-theme') || 'default')
  const [showSettings, setShowSettings] = useState(false)

  // Persist theme choice
  useEffect(() => {
    localStorage.setItem('glyph-theme', theme)
  }, [theme])

  const {
    decks, loading, error, fetchDecks,
    createDeck, deleteDeck, renameDeck, dismissError,
  } = useDecks(query)

  const nav = useNavigation(fetchDecks)

  // ---- Deck CRUD handlers ----
  const handleSaveDeck = async (name) => {
    await createDeck(name)
    setShowAddModal(false)
  }

  const confirmDeleteDeck = async () => {
    if (!deleteConfirm) return
    await deleteDeck(deleteConfirm.id)
    nav.resetAfterDeckDelete()
    setDeleteConfirm(null)
  }

  const confirmRenameDeck = async (newName) => {
    if (!renameTarget) return
    const trimmed = newName.trim()
    if (!trimmed || trimmed === renameTarget.name) return
    await renameDeck(renameTarget.id, trimmed)
    nav.updateSelectedDeckName(renameTarget.id, trimmed)
    setRenameTarget(null)
  }

  const handleSaveNote = async (deckId, note, noteId) => {
    try {
      await nav.saveNote(deckId, note, noteId)
    } catch (e) {
      console.error('Failed to save note:', e)
      throw e
    }
  }

  return (
    <ThemeContext.Provider value={theme}>
    <div data-theme={theme} className="h-screen overflow-hidden bg-black text-white flex flex-col items-center relative">
      {/* Background orbs — only in liquid-glass theme */}
      {theme === 'liquid-glass' && (
        <div className="fixed inset-0 overflow-hidden pointer-events-none" aria-hidden="true">
          <div className="absolute -top-20 -left-20 w-[30rem] h-[30rem] rounded-full bg-blue-600/20 blur-[100px]" />
          <div className="absolute top-1/4 -right-20 w-[25rem] h-[25rem] rounded-full bg-purple-600/20 blur-[100px]" />
          <div className="absolute -bottom-20 left-1/3 w-[28rem] h-[28rem] rounded-full bg-emerald-600/15 blur-[100px]" />
          <div className="absolute top-1/2 right-1/4 w-[20rem] h-[20rem] rounded-full bg-amber-600/10 blur-[80px]" />
        </div>
      )}

      <div className="w-full max-w-3xl flex flex-col flex-1 min-h-0 px-4 relative z-10">
        {nav.selectedDeck && nav.editingNote ? (
          <AddNotePage
            deck={nav.selectedDeck}
            note={nav.editingNote}
            onBack={nav.closeEditNote}
            onSave={handleSaveNote}
          />
        ) : nav.selectedDeck && nav.showBrowsePage ? (
          <BrowsePage
            deck={nav.selectedDeck}
            onBack={nav.closeBrowse}
            onAddNote={nav.openAddNoteFromBrowse}
            onEditNote={nav.openEditNoteFromBrowse}
            onDeleteNote={nav.deleteNote}
          />
        ) : nav.selectedDeck && nav.showStudyPage ? (
          <StudyPage
            deck={nav.selectedDeck}
            filter={nav.studyFilter}
            onBack={nav.closeStudy}
            onEditNote={nav.openEditNoteFromStudy}
            onAddNote={nav.openAddNoteFromStudy}
            onGoHome={nav.goHomeFromStudy}
          />
        ) : nav.selectedDeck && nav.showAddNotePage ? (
          <AddNotePage
            deck={nav.selectedDeck}
            onBack={nav.closeAddNote}
            onSave={handleSaveNote}
          />
        ) : nav.selectedDeck ? (
          <DeckPreview
            deck={nav.selectedDeck}
            onBack={nav.goBackToDecks}
            onRename={setRenameTarget}
            onDelete={setDeleteConfirm}
            onAddNote={nav.openAddNoteFromDeck}
            onStudy={nav.openStudy}
            onBrowse={nav.openBrowse}
            onImportComplete={fetchDecks}
          />
        ) : (
          <>
            <Header onSettingsClick={() => setShowSettings(true)} />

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
                onDeckClick={nav.openDeck}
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

      <SettingsDialog
        open={showSettings}
        onClose={() => setShowSettings(false)}
        theme={theme}
        onThemeChange={setTheme}
      />
    </div>
    </ThemeContext.Provider>
  )
}

export default App
