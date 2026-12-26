import { InboxIcon } from './icons'

/// Deck table — header row + clickable data rows + empty state.
/// Columns: Deck Name | Total | New | Due
/// Total/New/Due are stub values for now — only deck name is real.
/// Rows are clickable — onDeckClick fires with the deck.
export function DeckTable({ decks, loading, query, onDeckClick }) {
  return (
    <div className="glow border border-term-faint overflow-hidden">
      {/* Table header */}
      <div className="grid grid-cols-[2fr_1fr_1fr_1fr] bg-term-surface border-b border-term-faint shrink-0">
        <div className="px-4 py-3 text-xs font-medium text-term-green uppercase tracking-wider">
          Deck Name
        </div>
        <div className="px-4 py-3 text-xs font-medium text-term-green uppercase tracking-wider text-center">
          Total
        </div>
        <div className="px-4 py-3 text-xs font-medium text-term-green uppercase tracking-wider text-center">
          New
        </div>
        <div className="px-4 py-3 text-xs font-medium text-term-green uppercase tracking-wider text-center">
          Due
        </div>
      </div>

      {/* Body */}
      <div className="scroll-overlay">
        {loading ? (
          <LoadingRows />
        ) : decks.length === 0 ? (
          <EmptyState query={query} />
        ) : (
          <div className="divide-y divide-term-faint">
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
      className="btn w-full grid grid-cols-[2fr_1fr_1fr_1fr] px-4 py-3.5 items-center text-left"
    >
      <div className="text-sm text-term-green truncate">{deck.name}</div>
      <div className="text-sm text-term-green text-center">{deck.total ?? 0}</div>
      <div className="text-sm text-term-green text-center">{deck.newCount ?? 0}</div>
      <div className="text-sm text-term-green text-center">{deck.due ?? 0}</div>
    </button>
  )
}

function LoadingRows() {
  return (
    <div className="divide-y divide-term-faint">
      {[...Array(5)].map((_, i) => (
        <div key={i} className="grid grid-cols-[2fr_1fr_1fr_1fr] px-4 py-4 items-center">
          <div className="h-4 bg-term-surface rounded w-3/4 animate-pulse" />
          <div className="h-4 bg-term-surface rounded w-1/3 mx-auto animate-pulse" />
          <div className="h-4 bg-term-surface rounded w-1/3 mx-auto animate-pulse" />
          <div className="h-4 bg-term-surface rounded w-1/3 mx-auto animate-pulse" />
        </div>
      ))}
    </div>
  )
}

function EmptyState({ query }) {
  return (
    <div className="py-16 flex flex-col items-center gap-2">
      <InboxIcon className="w-12 h-12 text-term-dim" />
      <p className="text-term-dim text-sm">
        {query ? `No results for "${query}"` : 'No decks yet'}
      </p>
    </div>
  )
}
