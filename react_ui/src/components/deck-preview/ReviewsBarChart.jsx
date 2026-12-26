import { cardClass } from './cardClass'

/// Bar chart: reviews per day (last 14 days).
export function ReviewsBarChart({ data }) {
  const entries = Object.entries(data || {}).slice(-14)
  const max = Math.max(...entries.map(([, v]) => v), 1)

  return (
    <div className={`${cardClass()} px-4 py-4`}>
      <p className="text-xs text-term-green font-medium uppercase tracking-wider mb-3">
        Reviews · Last 14 days
      </p>
      <div className="flex items-end gap-1 h-24">
        {entries.map(([date, count]) => {
          const day = date.slice(8) // DD part
          const height = max > 0 ? (count / max) * 100 : 0
          return (
            <div key={date} className="flex-1 flex flex-col items-center gap-1 group relative">
              <div
                className="w-full rounded-t-sm bg-chart-new/70 hover:bg-chart-new transition-colors min-h-[2px]"
                style={{ height: `${Math.max(height, 2)}%` }}
              />
              <span className="text-[9px] text-term-dim tabular-nums">
                {day}
              </span>
              {/* Tooltip */}
              <div className="absolute bottom-full mb-1 hidden group-hover:block bg-term-surface border border-term-faint rounded px-2 py-1 text-[10px] text-term-green whitespace-nowrap z-10">
                {date}: {count} review{count !== 1 ? 's' : ''}
              </div>
            </div>
          )
        })}
      </div>
    </div>
  )
}
