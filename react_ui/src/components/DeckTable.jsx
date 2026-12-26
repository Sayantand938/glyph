import { InboxIcon } from './icons'

/// Deck table — header row + clickable data rows + empty state.
/// Columns: Deck Name | Total | New | Due
/// Total/New/Due are stub values for now — only deck name is real.
/// Rows are clickable — onDeckClick fires with the deck.
export function DeckTable({ decks, loading, query, onDeckClick }) {
  return (
    <div className="border border-zinc-800 rounded-lg overflow-hidden flex flex-col flex-1 min-h-0">
      {/* Table header */}
      <div className="grid grid-cols-[2fr_1fr_1fr_1fr] bg-zinc-900 border-b border-zinc-800 shrink-0">
        <div className="px-4 py-3 text-xs font-medium text-zinc-500 uppercase tracking-wider">
          Deck Name
        </div>
        <div className="px-4 py-3 text-xs font-medium text-zinc-500 uppercase tracking-wider text-center">
          Total
        </div>
        <div className="px-4 py-3 text-xs font-medium text-zinc-500 uppercase tracking-wider text-center">
          New
        </div>
        <div className="px-4 py-3 text-xs font-medium text-zinc-500 uppercase tracking-wider text-center">
          Due
        </div>
      </div>

      {/* Body */}
      <div className="flex-1 overflow-y-auto">
        {loading ? (
          <LoadingRows />
        ) : decks.length === 0 ? (
          <EmptyState query={query} />
        ) : (
          <div className="divide-y divide-zinc-800">
            {decks.map((deck) => (
              <DeckRow key={deck.id} deck={deck} onClick={() => onDeckClick(deck)} />
            ))}
          </div>
        )}
      </div>
    </div>
  )
}

function DeckRow({ deck, onClick }) {
  return (
    <button
      type="button"
      onClick={onClick}
      className="w-full grid grid-cols-[2fr_1fr_1fr_1fr] px-4 py-3.5 items-center hover:bg-zinc-900/50 transition-colors cursor-pointer text-left"
    >
      <div className="text-sm text-white truncate">{deck.name}</div>
      <div className="text-sm text-zinc-400 text-center">{deck.total ?? 0}</div>
      <div className="text-sm text-zinc-400 text-center">{deck.newCount ?? 0}</div>
      <div className="text-sm text-zinc-400 text-center">{deck.due ?? 0}</div>
    </button>
  )
}

function LoadingRows() {
  return (
    <div className="divide-y divide-zinc-800">
      {[...Array(5)].map((_, i) => (
        <div key={i} className="grid grid-cols-[2fr_1fr_1fr_1fr] px-4 py-4 items-center">
          <div className="h-4 bg-zinc-800/50 rounded w-3/4 animate-pulse" />
          <div className="h-4 bg-zinc-800/50 rounded w-1/3 mx-auto animate-pulse" />
          <div className="h-4 bg-zinc-800/50 rounded w-1/3 mx-auto animate-pulse" />
          <div className="h-4 bg-zinc-800/50 rounded w-1/3 mx-auto animate-pulse" />
        </div>
      ))}
    </div>
  )
}

function EmptyState({ query }) {
  return (
    <div className="py-16 flex flex-col items-center gap-2">
      <InboxIcon className="w-12 h-12 text-zinc-700" />
      <p className="text-zinc-600 text-sm">
        {query ? `No results for "${query}"` : 'No decks yet'}
      </p>
    </div>
  )
}
