/// API client for the Glyph dart_server backend.

const API_BASE = import.meta.env.VITE_API_URL || 'http://localhost:8899'

// Artificial delay for testing skeleton loaders (dev only).
// Enable with ?slow=3000 in URL (milliseconds), persisted in sessionStorage.
function getSimulatedDelay() {
  const params = new URLSearchParams(window.location.search)
  const slow = params.get('slow')
  if (slow !== null) {
    sessionStorage.setItem('glyph_slow', slow)
    return parseInt(slow, 10) || 0
  }
  return parseInt(sessionStorage.getItem('glyph_slow') || '0', 10) || 0
}

async function request(path, options = {}) {
  if (import.meta.env.DEV) {
    const delay = getSimulatedDelay()
    if (delay > 0) {
      await new Promise((resolve) => setTimeout(resolve, delay))
    }
  }

  const res = await fetch(`${API_BASE}${path}`, {
    headers: { 'Content-Type': 'application/json' },
    ...options,
  })

  if (res.status === 204) return null

  const data = await res.json()
  if (!res.ok) {
    throw new Error(data.error || `HTTP ${res.status}`)
  }
  return data
}

export const api = {
  // ---- Decks ----
  listDecks: () => request('/api/decks'),

  createDeck: (name) =>
    request('/api/decks', {
      method: 'POST',
      body: JSON.stringify({ name }),
    }),

  deleteDeck: (id) =>
    request(`/api/decks/${id}`, { method: 'DELETE' }),

  updateDeck: (id, name) =>
    request(`/api/decks/${id}`, {
      method: 'PUT',
      body: JSON.stringify({ name }),
    }),

  searchDecks: (query) => request(`/api/decks/search/${encodeURIComponent(query)}`),

  // ---- Notes ----
  listNotes: (deckId) => request(`/api/decks/${deckId}/notes`),

  createNote: (deckId, note) =>
    request(`/api/decks/${deckId}/notes`, {
      method: 'POST',
      body: JSON.stringify(note),
    }),

  updateNote: (deckId, noteId, note) =>
    request(`/api/decks/${deckId}/notes/${noteId}`, {
      method: 'PUT',
      body: JSON.stringify(note),
    }),

  deleteNote: (deckId, noteId) =>
    request(`/api/decks/${deckId}/notes/${noteId}`, { method: 'DELETE' }),

  // ---- Media (note images — files on disk, paths in the DB) ----

/// Uploads raw image bytes to the server, which saves them to data/media/.
/// Returns the relative path ('media/<file>') to store on the note.
uploadImage: async (blob, ext = 'png') => {
  const res = await fetch(`${API_BASE}/api/media?ext=${ext}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/octet-stream' },
    body: blob,
  })
  const data = await res.json()
  if (!res.ok) {
    throw new Error(data.error || `HTTP ${res.status}`)
  }
  return data.path
},

/// Absolute URL for a stored image path — used as <img src>.
mediaUrl: (path) => `${API_BASE}/${path}`,

// ---- Study (FSRS-6) ----
  getStudySession: (deckId, filter = 'all') =>
    request(`/api/decks/${deckId}/study?filter=${filter}`),

  reviewCard: (deckId, review, filter = 'all') =>
    request(`/api/decks/${deckId}/study/review?filter=${filter}`, {
      method: 'POST',
      body: JSON.stringify(review),
    }),

  getDeckStats: (deckId) => request(`/api/decks/${deckId}/stats`),

  // ---- Review Logs (export/import) ----
  listReviewLogs: (deckId) => request(`/api/decks/${deckId}/review-logs`),

  createReviewLog: (deckId, log) =>
    request(`/api/decks/${deckId}/review-logs`, {
      method: 'POST',
      body: JSON.stringify(log),
    }),

  restoreFsrsState: (deckId, noteId, fsrs) =>
    request(`/api/decks/${deckId}/notes/${noteId}/fsrs`, {
      method: 'PUT',
      body: JSON.stringify(fsrs),
    }),
}
