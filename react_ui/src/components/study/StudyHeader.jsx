import { ArrowLeftIcon } from '../icons'

/// Study page header — back button, deck name, filter badge, session stats.
export function StudyHeader({ deck, onBack, stats, filter = 'all' }) {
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
