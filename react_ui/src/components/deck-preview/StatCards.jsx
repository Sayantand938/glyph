import { useTheme } from '../../ThemeContext'
import { cardClass } from './cardClass'

/// Row of stat cards: Total, New, Learning, Due, Mature.
export function StatCards({ stats }) {
  const theme = useTheme()
  if (!stats) return null

  const cards = [
    { label: 'Total', value: stats.total, color: 'text-zinc-300', glass: '' },
    { label: 'New', value: stats.newCount, color: 'text-blue-400', glass: 'liquid-glass-blue' },
    { label: 'Learning', value: stats.learningCount, color: 'text-amber-400', glass: 'liquid-glass-amber' },
    { label: 'Due', value: stats.dueCount, color: 'text-emerald-400', glass: 'liquid-glass-emerald' },
    { label: 'Mature', value: stats.reviewCount, color: 'text-zinc-400', glass: '' },
  ]

  return (
    <div className="grid grid-cols-5 gap-3">
      {cards.map((card) => (
        <div
          key={card.label}
          className={`${cardClass(theme, card.glass)} flex flex-col items-center gap-1 px-3 py-4`}
        >
          <span className={`text-2xl font-bold tabular-nums ${card.color}`}>
            {card.value}
          </span>
          <span className="text-[10px] text-zinc-500 font-medium uppercase tracking-wider">
            {card.label}
          </span>
        </div>
      ))}
    </div>
  )
}
