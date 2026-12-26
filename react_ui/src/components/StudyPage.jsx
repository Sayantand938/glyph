import { MarkdownText } from './MarkdownText'
import { NoteImage } from './NoteImage'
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
        <StudyHeader deck={deck} onBack={onBack} />
        <div className="px-1 pt-6">
          <StudyCardSkeleton />
        </div>
      </div>
    )
  }

  if (error) {
    return (
      <div className="flex flex-col flex-1 min-h-0">
        <StudyHeader deck={deck} onBack={onBack} />
        <div className="flex-1 flex items-center justify-center">
          <p className="text-term-red text-sm">{error}</p>
        </div>
      </div>
    )
  }

  // Session complete
  if (!currentCard) {
    return (
      <div className="flex flex-col flex-1 min-h-0">
        <StudyHeader deck={deck} onBack={onBack} />
        <div className="flex-1 flex flex-col items-center justify-center gap-4">
          <div className="text-5xl">🎉</div>
          <h2 className="text-xl font-bold text-term-green">Session Complete!</h2>
          <p className="text-sm text-term-green">
            Reviewed {reviewedCount} card{reviewedCount !== 1 ? 's' : ''}
          </p>
          <button
            type="button"
            onClick={onBack}
            className="btn mt-4 px-6 py-3 text-sm"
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
  // Grade from the card itself (answer ships with nextCard) so feedback is
  // instant — reviewResult only arrives after the server round-trip, and
  // using it alone caused a red flash on the selected option before the
  // correct green/red state rendered.
  const correctAnswer = reviewResult?.correctAnswer ?? currentCard.answer

  return (
    <div
      className="flex flex-col flex-1 min-h-0"
      onTouchStart={handleTouchStart}
      onTouchEnd={handleTouchEnd}
    >
      <StudyHeader deck={deck} onBack={onBack} stats={stats} />

      {/* Question */}
      <div className="px-1 pt-6 pb-4">
        {(currentCard.tags || filter !== 'all') && (
          <div className="flex flex-wrap gap-1.5 mb-3">
            {filter !== 'all' && (
              <span className="badge text-term-dim text-xs">
                {filter === 'new' ? 'New' : 'Due'}
              </span>
            )}
            {currentCard.tags && currentCard.tags.split(',').map((tag) => (
              <span
                key={tag.trim()}
                className="badge text-term-dim text-xs"
              >
                {tag.trim()}
              </span>
            ))}
          </div>
        )}
        <div className="text-lg font-medium text-term-green leading-relaxed">
          <MarkdownText>{currentCard.question}</MarkdownText>
        </div>
        <NoteImage path={currentCard.imagePath} className="mt-3" />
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
      {answered && (
        <ExplanationBox explanation={reviewResult?.explanation ?? currentCard.explanation} />
      )}
    </div>
  )
}
