import { useState, useEffect, useCallback } from 'react'
import { api } from '../api'

/// Hook for deck list data: fetching, searching, and CRUD operations.
export function useDecks(query) {
  const [decks, setDecks] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)

  const fetchDecks = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const data = query.trim()
        ? await api.searchDecks(query.trim())
        : await api.listDecks()

      const withCounts = data.map((deck) => ({
        ...deck,
        total: deck.noteCount ?? 0,
        newCount: deck.newCount ?? 0,
        due: deck.dueCount ?? 0,
      }))
      setDecks(withCounts)
    } catch (e) {
      console.error('Failed to fetch decks:', e)
      setError('Cannot reach server. Make sure dart_server is running on port 8899.')
      setDecks([])
    } finally {
      setLoading(false)
    }
  }, [query])

  useEffect(() => {
    const timer = setTimeout(fetchDecks, 200) // debounce search
    return () => clearTimeout(timer)
  }, [fetchDecks])

  const createDeck = async (name) => {
    try {
      await api.createDeck(name)
      await fetchDecks()
    } catch (e) {
      console.error('Failed to save deck:', e)
      setError('Failed to save deck. Is the server running?')
      throw e
    }
  }

  const deleteDeck = async (deckId) => {
    try {
      await api.deleteDeck(deckId)
      await fetchDecks()
    } catch (e) {
      console.error('Failed to delete deck:', e)
      setError('Failed to delete deck. Is the server running?')
    }
  }

  const renameDeck = async (deckId, newName) => {
    try {
      await api.updateDeck(deckId, newName)
      await fetchDecks()
    } catch (e) {
      console.error('Failed to rename deck:', e)
      setError('Failed to rename deck. Is the server running?')
    }
  }

  const dismissError = () => setError(null)

  return {
    decks,
    loading,
    error,
    fetchDecks,
    createDeck,
    deleteDeck,
    renameDeck,
    dismissError,
  }
}
