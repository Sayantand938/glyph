import { MarkdownText } from '../MarkdownText'

/// Single MCQ option button with number badge and correct/wrong feedback.
export function OptionButton({
  index,
  option,
  isSelected,
  isCorrect,
  showFeedback,
  answered,
  onClick,
}) {
  let style = 'bg-zinc-900 shadow-lg shadow-black/50 hover:bg-white/[0.05]'
  if (showFeedback) {
    if (isCorrect) {
      style = 'bg-emerald-950/50 shadow-lg shadow-emerald-950/30'
    } else if (isSelected && !isCorrect) {
      style = 'bg-red-950/50 shadow-lg shadow-red-950/30'
    } else {
      style = 'bg-zinc-900 shadow-lg shadow-black/50 opacity-50'
    }
  }

  return (
    <button
      type="button"
      onClick={onClick}
      disabled={answered}
      className={`w-full flex items-center gap-3 px-4 py-3 rounded-lg text-left transition-all ${style} ${answered ? 'cursor-default' : 'cursor-pointer'}`}
    >
      {/* Number badge */}
      <span
        className={`w-7 h-7 rounded-md flex items-center justify-center text-xs font-bold shrink-0 ${
          showFeedback && isCorrect
            ? 'bg-emerald-500 text-white'
            : showFeedback && isSelected && !isCorrect
              ? 'bg-red-500 text-white'
              : 'bg-zinc-800 text-zinc-400'
        }`}
      >
        {index}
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
}
