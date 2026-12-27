import { MarkdownText } from '../MarkdownText'

/// Single MCQ option button with number badge and correct/wrong feedback.
/// Feedback tints match the Flutter study_option_button.dart values:
/// correct = 6% green bg + green border, wrong = 4% red bg + red border.
/// (The old bg-emerald-950/50 / bg-red-950/50 classes were dead — the
/// generic button rule beat them on specificity, so no tint rendered.)
export function OptionButton({
  index,
  option,
  isSelected,
  isCorrect,
  showFeedback,
  answered,
  onClick,
}) {
  let style = ''
  if (showFeedback) {
    if (isCorrect) {
      style = 'bg-term-green/6 border-term-green'
    } else if (isSelected && !isCorrect) {
      style = 'bg-term-red/4 border-term-red'
    } else {
      style = 'opacity-50'
    }
  }

  return (
    <button
      type="button"
      onClick={onClick}
      disabled={answered}
      className={`btn w-full flex items-center gap-3 px-4 py-3 text-left ${style}`}
    >
      {/* Number badge */}
      <span
        className={`w-7 h-7 rounded-md flex items-center justify-center text-xs font-bold shrink-0 ${
          showFeedback && isCorrect
            ? 'bg-term-green text-black'
            : showFeedback && isSelected && !isCorrect
              ? 'bg-term-red text-black'
              : 'bg-term-surface border border-term-faint text-term-dim'
        }`}
      >
        {index}
      </span>
      {/* normal-case: .btn sets text-transform: uppercase, which would
          visually corrupt rendered math (KaTeX glyphs) and plain option
          text. Content must never be case-transformed. */}
      <span className="text-sm text-term-green flex-1 normal-case">
        <MarkdownText>{option}</MarkdownText>
      </span>
      {/* Feedback icon */}
      {showFeedback && isCorrect && (
        <span className="text-term-green text-lg">✓</span>
      )}
      {showFeedback && isSelected && !isCorrect && (
        <span className="text-term-red text-lg">✗</span>
      )}
    </button>
  )
}
