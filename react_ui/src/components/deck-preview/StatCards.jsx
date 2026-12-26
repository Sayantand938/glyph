import { cardClass } from './cardClass'

/// Row of stat cards: Total, New, Learning, Due, Mature.
export function StatCards({ stats }) {
  if (!stats) return null

  const cards = [
    { label: 'Total', value: stats.total },
    { label: 'New', value: stats.newCount },
    { label: 'Learning', value: stats.learningCount },
    { label: 'Due', value: stats.dueCount },
    { label: 'Mature', value: stats.reviewCount },
  ]

  return (
    <div className="grid grid-cols-5 gap-3">
      {cards.map((card) => (
        <div
          key={card.label}
          className={`${cardClass()} flex flex-col items-center gap-1 px-3 py-4`}
        >
          <span className="text-2xl font-bold tabular-nums text-term-green">
            {card.value}
          </span>
          <span className="text-[10px] text-term-green font-medium uppercase tracking-wider">
            {card.label}
          </span>
        </div>
      ))}
    </div>
  )
}
