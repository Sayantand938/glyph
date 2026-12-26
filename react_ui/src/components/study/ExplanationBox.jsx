import { MarkdownText } from '../MarkdownText'

/// Explanation box — shown after answering a card.
export function ExplanationBox({ explanation }) {
  if (!explanation) return null

  return (
    <div className="px-1 pb-6">
      <div className="rounded-lg bg-zinc-900 shadow-lg shadow-black/50 px-4 py-3">
        <p className="text-xs text-zinc-500 font-medium uppercase tracking-wider mb-1">
          Explanation
        </p>
        <div className="text-[15px] text-zinc-300 leading-relaxed">
          <MarkdownText>{explanation}</MarkdownText>
        </div>
      </div>
    </div>
  )
}
