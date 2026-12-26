import { useState, useEffect, useCallback, useRef } from 'react'
import { ArrowLeftIcon } from './icons'
import { MarkdownText } from './MarkdownText'
import { StudyCardSkeleton } from './Skeleton'
import { api } from '../api'

/// Study page — FSRS-6 flashcard study session.
/// Shows one MCQ at a time. Click an option → instant feedback + auto-rating.
///
/// Keyboard shortcuts:
///   1-4     → select option (before answering)
///   Space   → next card (after answering)
///   e       → edit current note
///   a       → add new note to this deck
///   d       → back to home (deck list)
///   swipe right → next card (touch)
export function StudyPage({ deck, onBack, onEditNote, onAddNote, onGoHome, filter = 'all' }) {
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

  // Load initial study session
  useEffect(() => {
    loadStudySession()
  }, [deck.id, filter])

  const loadStudySession = async () => {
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
  }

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
      // Store next card but don't show yet — user advances with space/swipe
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
      // Session complete — reload to check for any remaining due cards
      setCurrentCard(null)
      loadStudySession()
    }
  }, [answered, currentCard])

  // Keyboard: 1-4 → select option, Space → next card, E → edit, A → add note, D → home
  useEffect(() => {
    const handler = (e) => {
      // Number keys 1-4: select option (only before answering)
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
    // Swipe right: horizontal > 80px and more horizontal than vertical
    if (deltaX > 80 && Math.abs(deltaX) > Math.abs(deltaY) * 2) {
      handleNext()
    }
    touchStartX.current = null
    touchStartY.current = null
  }

  // ---- Render ----

  if (loading) {
    return (
      <div className="flex flex-col flex-1 min-h-0">
        <StudyHeader deck={deck} onBack={onBack} filter={filter} />
        <div className="px-1 pt-6">
          <StudyCardSkeleton />
        </div>
      </div>
    )
  }

  if (error) {
    return (
      <div className="flex flex-col flex-1 min-h-0">
        <StudyHeader deck={deck} onBack={onBack} filter={filter} />
        <div className="flex-1 flex items-center justify-center">
          <p className="text-red-400 text-sm">{error}</p>
        </div>
      </div>
    )
  }

  // Session complete
  if (!currentCard) {
    return (
      <div className="flex flex-col flex-1 min-h-0">
        <StudyHeader deck={deck} onBack={onBack} filter={filter} />
        <div className="flex-1 flex flex-col items-center justify-center gap-4">
          <div className="text-5xl">🎉</div>
          <h2 className="text-xl font-bold text-white">Session Complete!</h2>
          <p className="text-sm text-zinc-400">
            Reviewed {reviewedCount} card{reviewedCount !== 1 ? 's' : ''}
          </p>
          <button
            type="button"
            onClick={onBack}
            className="mt-4 px-6 py-3 rounded-lg bg-zinc-800 hover:bg-zinc-700 text-white text-sm font-medium transition-colors cursor-pointer"
          >
            Back to Deck
          </button>
        </div>
      </div>
    )
  }

  const options = [
    currentCard.option1,
    currentCard.option2,
    currentCard.option3,
    currentCard.option4,
  ]

  const correctAnswer = reviewResult?.correctAnswer

  return (
    <div
      className="flex flex-col flex-1 min-h-0"
      onTouchStart={handleTouchStart}
      onTouchEnd={handleTouchEnd}
    >
      <StudyHeader
        deck={deck}
        onBack={onBack}
        stats={stats}
        filter={filter}
      />

      {/* Question */}
      <div className="px-1 pt-6 pb-4">
        {/* Tags */}
        {currentCard.tags && (
          <div className="flex flex-wrap gap-1.5 mb-3">
            {currentCard.tags.split(',').map((tag) => (
              <span
                key={tag.trim()}
                className="px-2 py-0.5 rounded-md bg-zinc-800/80 border border-zinc-700/50 text-xs text-zinc-400"
              >
                {tag.trim()}
              </span>
            ))}
          </div>
        )}
        <div className="text-lg font-medium text-white leading-relaxed">
          <MarkdownText>{currentCard.question}</MarkdownText>
        </div>
      </div>

      {/* Options */}
      <div className="flex flex-col gap-2 px-1 pb-4">
        {options.map((option, i) => {
          const idx = i + 1
          const isSelected = selectedOption === idx
          const isCorrect = correctAnswer === idx
          const showFeedback = answered

          let style = 'bg-zinc-900 shadow-lg shadow-black/50 hover:bg-white/[0.05]'
          if (showFeedback) {
            if (isCorrect) {
              style = 'bg-emerald-950/50 shadow-lg shadow-emerald-950/30 ring-1 ring-emerald-500/30'
            } else if (isSelected && !isCorrect) {
              style = 'bg-red-950/50 shadow-lg shadow-red-950/30 ring-1 ring-red-500/30'
            } else {
              style = 'bg-zinc-900 shadow-lg shadow-black/50 opacity-50'
            }
          }

          return (
            <button
              key={idx}
              type="button"
              onClick={() => handleOptionClick(idx)}
              disabled={answered}
              className={`w-full flex items-center gap-3 px-4 py-3 rounded-lg text-left transition-all ${style} ${answered ? 'cursor-default' : 'cursor-pointer'}`}
            >
              {/* Badge */}
              <span
                className={`w-7 h-7 rounded-md flex items-center justify-center text-xs font-bold shrink-0 ${
                  showFeedback && isCorrect
                    ? 'bg-emerald-500 text-white'
                    : showFeedback && isSelected && !isCorrect
                      ? 'bg-red-500 text-white'
                      : 'bg-zinc-800 text-zinc-400'
                }`}
              >
                {idx}
              </span>
              <span className="text-sm text-white flex-1">
                <MarkdownText>{option}</MarkdownText>
              </span>
              {/* Feedback icon */}
              {showFeedback && isCorrect && (
                <span className="text-emerald-400 text-lg">✓</span>
              )}
              {showFeedback && isSelected && !isCorrect && (
                <span className="text-red-400 text-lg">✗</span>
              )}
            </button>
          )
        })}
      </div>

      {/* Explanation — shown after answering */}
      {answered && reviewResult?.explanation && (
        <div className="px-1 pb-6">
          <div className="rounded-lg bg-zinc-900 shadow-lg shadow-black/50 px-4 py-3">
            <p className="text-xs text-zinc-500 font-medium uppercase tracking-wider mb-1">
              Explanation
            </p>
            <div className="text-[15px] text-zinc-300 leading-relaxed">
              <MarkdownText>{reviewResult.explanation}</MarkdownText>
            </div>
          </div>
        </div>
      )}

    </div>
  )
}

function StudyHeader({ deck, onBack, stats, filter = 'all' }) {
  return (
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
      {filter !== 'all' && (
        <span
          className={`px-2 py-0.5 rounded-md border text-xs font-medium shrink-0 ${
            filter === 'new'
              ? 'bg-blue-950/50 border-blue-900/50 text-blue-400'
              : 'bg-emerald-950/50 border-emerald-900/50 text-emerald-400'
          }`}
        >
          {filter === 'new' ? 'New' : 'Due'}
        </span>
      )}
      {stats && (
        <div className="flex items-center gap-3 text-xs shrink-0 tabular-nums">
          <span className="text-zinc-500">
            <span className="text-zinc-300 font-medium">{stats.total}</span> total
          </span>
          <span className="text-zinc-600">·</span>
          <span className="text-zinc-500">
            <span className="text-blue-400 font-medium">{stats.newCount}</span> new
          </span>
          <span className="text-zinc-600">·</span>
          <span className="text-zinc-500">
            <span className="text-emerald-400 font-medium">{stats.dueCount}</span> due
          </span>
        </div>
      )}
    </div>
  )
}
