import { ArrowLeftIcon } from '../icons'

/// Study page header — back button, deck name, session stats.
/// The NEW/DUE filter badge lives in the tags row above the question
/// (StudyPage), not here.
export function StudyHeader({ deck, onBack, stats }) {
  return (
    <div className="flex items-center gap-3 py-5 border-b border-term-faint">
      <button
        type="button"
        onClick={onBack}
        className="icon-btn"
        aria-label="Back"
      >
        <ArrowLeftIcon className="w-5 h-5" />
      </button>
      <h1 className="text-xl font-bold tracking-tight text-term-green truncate flex-1">
        {deck.name}
      </h1>
      {stats && (
        <div className="flex items-center gap-3 text-xs shrink-0 tabular-nums">
          <span className="text-term-green">
            <span className="text-term-green font-medium">{stats.total}</span> total
          </span>
          <span className="text-term-dim">·</span>
          <span className="text-term-green">
            <span className="text-term-green font-medium">{stats.newCount}</span> new
          </span>
          <span className="text-term-dim">·</span>
          <span className="text-term-green">
            <span className="text-term-green font-medium">{stats.dueCount}</span> due
          </span>
        </div>
      )}
    </div>
  )
}
