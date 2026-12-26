import { useState } from 'react'
import { Header } from './components/Header'
import { SearchBar } from './components/SearchBar'
import { AddButton } from './components/AddButton'
import { DeckTable } from './components/DeckTable'
import { AddDeckModal } from './components/AddDeckModal'
import { DeckPreview } from './components/DeckPreview'
import { AddNotePage } from './components/AddNotePage'
import { StudyPage } from './components/StudyPage'
import { BrowsePage } from './components/BrowsePage'
import { NotePreviewPage } from './components/NotePreviewPage'
import { ConfirmDialog, PromptDialog } from './components/Dialog'
import { SettingsDialog } from './components/SettingsDialog'
import { useDecks } from './hooks/useDecks'
import { useNavigation } from './hooks/useNavigation'

function App() {
  const [query, setQuery] = useState('')
  const [showAddModal, setShowAddModal] = useState(false)
  const [deleteConfirm, setDeleteConfirm] = useState(null)
  const [renameTarget, setRenameTarget] = useState(null)
  const [showSettings, setShowSettings] = useState(false)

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
    <div data-theme="terminal" className="h-screen overflow-hidden bg-term-bg text-term-green flex flex-col items-center relative">
      <div className="w-full max-w-3xl flex flex-col flex-1 min-h-0 px-4 relative z-10">
        {nav.selectedDeck && nav.editingNote ? (
          <AddNotePage
            deck={nav.selectedDeck}
            note={nav.editingNote}
            onBack={nav.closeEditNote}
            onSave={handleSaveNote}
          />
        ) : nav.selectedDeck && nav.previewingNote ? (
          <NotePreviewPage
            deck={nav.selectedDeck}
            note={nav.previewingNote}
            onBack={nav.closePreview}
          />
        ) : nav.selectedDeck && nav.showBrowsePage ? (
          <BrowsePage
            deck={nav.selectedDeck}
            onBack={nav.closeBrowse}
            onAddNote={nav.openAddNoteFromBrowse}
            onEditNote={nav.openEditNoteFromBrowse}
            onDeleteNote={nav.deleteNote}
            onPreviewNote={nav.openPreviewFromBrowse}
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
              <div className="mt-4 flex items-center justify-between gap-3 px-4 py-3 rounded-lg bg-term-red/10 border border-term-red/40">
                <p className="text-sm text-term-red">{error}</p>
                <button
                  type="button"
                  onClick={dismissError}
                  className="btn text-sm shrink-0"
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

            <div className="pb-4">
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
      />
    </div>
  )
}

export default App
