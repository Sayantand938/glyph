import { useState, useEffect, useCallback, useRef } from 'react'
import { api } from '../../api'

/// Custom hook for FSRS-6 study session state and logic.
/// Manages card loading, answer submission, keyboard shortcuts, and swipe gestures.
export function useStudySession(deck, filter, { onEditNote, onAddNote, onGoHome }) {
  const [stats, setStats] = useState(null)
  const [currentCard, setCurrentCard] = useState(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)

  // Answer state
  const [selectedOption, setSelectedOption] = useState(null)
  const [reviewResult, setReviewResult] = useState(null)
  const [answered, setAnswered] = useState(false)

  // Session tracking
  const [reviewedCount, setReviewedCount] = useState(0)
  const cardStartTime = useRef(null)

  // Swipe tracking
  const touchStartX = useRef(null)
  const touchStartY = useRef(null)

  const loadStudySession = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const data = await api.getStudySession(deck.id, filter)
      setStats(data.stats)
      setCurrentCard(data.nextCard)
      cardStartTime.current = Date.now()
    } catch (e) {
      console.error('Failed to load study session:', e)
      setError('Failed to load study session. Is the server running?')
    } finally {
      setLoading(false)
    }
  }, [deck.id, filter])

  useEffect(() => {
    loadStudySession()
  }, [loadStudySession])

  // Handle option click — submit review to backend
  const handleOptionClick = useCallback(async (optionIndex) => {
    if (answered || !currentCard) return

    setSelectedOption(optionIndex)
    setAnswered(true)

    const duration = cardStartTime.current
      ? Date.now() - cardStartTime.current
      : null

    try {
      const data = await api.reviewCard(deck.id, {
        noteId: currentCard.id,
        selectedOption: optionIndex,
        reviewDurationMs: duration,
      }, filter)
      setReviewResult(data.result)
      setReviewedCount((c) => c + 1)
      setStats(data.stats)
      setCurrentCard((prev) => ({ ...prev, _nextCard: data.nextCard }))
    } catch (e) {
      console.error('Failed to submit review:', e)
      setError('Failed to submit review.')
    }
  }, [answered, currentCard, deck.id, filter])

  // Advance to next card
  const handleNext = useCallback(() => {
    if (!answered) return
    const next = currentCard?._nextCard
    if (next) {
      setCurrentCard(next)
      setSelectedOption(null)
      setReviewResult(null)
      setAnswered(false)
      cardStartTime.current = Date.now()
    } else {
      setCurrentCard(null)
      loadStudySession()
    }
  }, [answered, currentCard, loadStudySession])

  // Keyboard: 1-4 → select option, Space → next card, E → edit, A → add note, D → home
  useEffect(() => {
    const handler = (e) => {
      if (!answered && currentCard) {
        if (e.code === 'Digit1') { e.preventDefault(); handleOptionClick(1); return }
        if (e.code === 'Digit2') { e.preventDefault(); handleOptionClick(2); return }
        if (e.code === 'Digit3') { e.preventDefault(); handleOptionClick(3); return }
        if (e.code === 'Digit4') { e.preventDefault(); handleOptionClick(4); return }
      }
      if (e.code === 'Space' && answered) {
        e.preventDefault()
        handleNext()
      } else if (e.code === 'KeyE' && currentCard && onEditNote) {
        e.preventDefault()
        onEditNote(currentCard)
      } else if (e.code === 'KeyA' && onAddNote) {
        e.preventDefault()
        onAddNote()
      } else if (e.code === 'KeyD' && onGoHome) {
        e.preventDefault()
        onGoHome()
      }
    }
    document.addEventListener('keydown', handler)
    return () => document.removeEventListener('keydown', handler)
  }, [answered, handleNext, handleOptionClick, currentCard, onEditNote, onAddNote, onGoHome])

  // Touch: swipe right → next card
  const handleTouchStart = (e) => {
    touchStartX.current = e.touches[0].clientX
    touchStartY.current = e.touches[0].clientY
  }

  const handleTouchEnd = (e) => {
    if (!answered || touchStartX.current === null) return
    const deltaX = e.changedTouches[0].clientX - touchStartX.current
    const deltaY = e.changedTouches[0].clientY - touchStartY.current
    if (deltaX > 80 && Math.abs(deltaX) > Math.abs(deltaY) * 2) {
      handleNext()
    }
    touchStartX.current = null
    touchStartY.current = null
  }

  return {
    stats,
    currentCard,
    loading,
    error,
    selectedOption,
    reviewResult,
    answered,
    reviewedCount,
    handleOptionClick,
    handleNext,
    handleTouchStart,
    handleTouchEnd,
  }
}
