import { MarkdownText } from './MarkdownText'
import { StudyCardSkeleton } from './Skeleton'
import { StudyHeader } from './study/StudyHeader'
import { OptionButton } from './study/OptionButton'
import { ExplanationBox } from './study/ExplanationBox'
import { useStudySession } from './study/useStudySession'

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
  const session = useStudySession(deck, filter, { onEditNote, onAddNote, onGoHome })
  const {
    stats, currentCard, loading, error,
    selectedOption, reviewResult, answered, reviewedCount,
    handleOptionClick, handleTouchStart, handleTouchEnd,
  } = session

  // ---- Render states ----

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
      <StudyHeader deck={deck} onBack={onBack} stats={stats} filter={filter} />

      {/* Question */}
      <div className="px-1 pt-6 pb-4">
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
          return (
            <OptionButton
              key={idx}
              index={idx}
              option={option}
              isSelected={selectedOption === idx}
              isCorrect={correctAnswer === idx}
              showFeedback={answered}
              answered={answered}
              onClick={() => handleOptionClick(idx)}
            />
          )
        })}
      </div>

      {/* Explanation */}
      {answered && <ExplanationBox explanation={reviewResult?.explanation} />}
    </div>
  )
}
