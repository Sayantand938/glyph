import { useState } from 'react'
import { api } from '../api'

/// Hook for app navigation state machine.
/// Manages which page is visible and transitions between pages.
/// Pages: home → deck preview → study/browse/add-note/edit-note
export function useNavigation(onDecksChanged) {
  const [selectedDeck, setSelectedDeck] = useState(null)
  const [showAddNotePage, setShowAddNotePage] = useState(false)
  const [showStudyPage, setShowStudyPage] = useState(false)
  const [studyFilter, setStudyFilter] = useState('all') // 'all' | 'new' | 'due'
  const [showBrowsePage, setShowBrowsePage] = useState(false)
  const [editingNote, setEditingNote] = useState(null)
  const [editNoteOrigin, setEditNoteOrigin] = useState('study') // 'study' | 'browse'
  const [addNoteOrigin, setAddNoteOrigin] = useState('deck') // 'deck' | 'study' | 'browse'
  const [previewingNote, setPreviewingNote] = useState(null)

  // ---- Deck-level navigation ----
  const openDeck = (deck) => setSelectedDeck(deck)

  const goBackToDecks = () => {
    setSelectedDeck(null)
    setShowAddNotePage(false)
    setShowStudyPage(false)
    setShowBrowsePage(false)
    setEditingNote(null)
    setPreviewingNote(null)
    setAddNoteOrigin('deck')
    setEditNoteOrigin('study')
  }

  // ---- Study page ----
  const openStudy = (filter = 'all') => {
    setStudyFilter(filter)
    setShowStudyPage(true)
  }

  const closeStudy = () => {
    setShowStudyPage(false)
    setEditingNote(null)
    setAddNoteOrigin('deck')
    setEditNoteOrigin('study')
    if (onDecksChanged) onDecksChanged()
  }

  const goHomeFromStudy = () => goBackToDecks()

  // ---- Browse page ----
  const openBrowse = () => setShowBrowsePage(true)
  const closeBrowse = () => setShowBrowsePage(false)

  // ---- Add note page ----
  const openAddNoteFromDeck = () => {
    setAddNoteOrigin('deck')
    setShowAddNotePage(true)
  }

  const openAddNoteFromStudy = () => {
    setAddNoteOrigin('study')
    setShowStudyPage(false)
    setShowAddNotePage(true)
  }

  const openAddNoteFromBrowse = () => {
    setAddNoteOrigin('browse')
    setShowBrowsePage(false)
    setShowAddNotePage(true)
  }

  const closeAddNote = () => {
    setShowAddNotePage(false)
    if (addNoteOrigin === 'study') setShowStudyPage(true)
    else if (addNoteOrigin === 'browse') setShowBrowsePage(true)
    setAddNoteOrigin('deck')
  }

  // ---- Edit note page ----
  const openEditNoteFromStudy = (note) => {
    setEditNoteOrigin('study')
    setEditingNote(note)
  }

  const openEditNoteFromBrowse = (note) => {
    setEditNoteOrigin('browse')
    setEditingNote(note)
  }

  const closeEditNote = () => {
    setEditingNote(null)
    if (editNoteOrigin === 'browse') setShowBrowsePage(true)
    // study origin: showStudyPage is still true, no action needed
  }

  // ---- Note preview page (study-mode dry run, from browse) ----
  const openPreviewFromBrowse = (note) => setPreviewingNote(note)

  const closePreview = () => setPreviewingNote(null)

  // ---- Note operations ----
  const saveNote = async (deckId, note, noteId) => {
    if (noteId) {
      await api.updateNote(deckId, noteId, note)
    } else {
      await api.createNote(deckId, note)
    }
  }

  const deleteNote = async (deckId, noteId) => {
    await api.deleteNote(deckId, noteId)
  }

  // ---- Reset after deck deletion ----
  const resetAfterDeckDelete = () => {
    setSelectedDeck(null)
    setShowAddNotePage(false)
    setShowStudyPage(false)
    setShowBrowsePage(false)
    setEditingNote(null)
    setPreviewingNote(null)
    setAddNoteOrigin('deck')
    setEditNoteOrigin('study')
  }

  // ---- Update selected deck name after rename ----
  const updateSelectedDeckName = (deckId, newName) => {
    if (selectedDeck?.id === deckId) {
      setSelectedDeck({ ...selectedDeck, name: newName })
    }
  }

  return {
    // State
    selectedDeck,
    showAddNotePage,
    showStudyPage,
    studyFilter,
    showBrowsePage,
    editingNote,
    previewingNote,
    // Deck navigation
    openDeck,
    goBackToDecks,
    resetAfterDeckDelete,
    updateSelectedDeckName,
    // Study
    openStudy,
    closeStudy,
    goHomeFromStudy,
    // Browse
    openBrowse,
    closeBrowse,
    // Add note
    openAddNoteFromDeck,
    openAddNoteFromStudy,
    openAddNoteFromBrowse,
    closeAddNote,
    // Edit note
    openEditNoteFromStudy,
    openEditNoteFromBrowse,
    closeEditNote,
    // Note preview
    openPreviewFromBrowse,
    closePreview,
    // Note operations
    saveNote,
    deleteNote,
  }
}
