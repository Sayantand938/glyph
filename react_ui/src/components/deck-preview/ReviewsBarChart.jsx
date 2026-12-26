import { useTheme } from '../../ThemeContext'
import { cardClass } from './cardClass'

/// Bar chart: reviews per day (last 14 days).
export function ReviewsBarChart({ data }) {
  const theme = useTheme()
  const entries = Object.entries(data || {}).slice(-14)
  const max = Math.max(...entries.map(([, v]) => v), 1)

  return (
    <div className={`${cardClass(theme)} px-4 py-4`}>
      <p className="text-xs text-zinc-500 font-medium uppercase tracking-wider mb-3">
        Reviews · Last 14 days
      </p>
      <div className="flex items-end gap-1 h-24">
        {entries.map(([date, count]) => {
          const day = date.slice(8) // DD part
          const height = max > 0 ? (count / max) * 100 : 0
          return (
            <div key={date} className="flex-1 flex flex-col items-center gap-1 group relative">
              <div
                className="w-full rounded-t-sm bg-blue-500/70 hover:bg-blue-400 transition-colors min-h-[2px]"
                style={{ height: `${Math.max(height, 2)}%` }}
              />
              <span className="text-[9px] text-zinc-600 tabular-nums">
                {day}
              </span>
              {/* Tooltip */}
              <div className="absolute bottom-full mb-1 hidden group-hover:block bg-zinc-800 border border-zinc-700 rounded px-2 py-1 text-[10px] text-zinc-300 whitespace-nowrap z-10">
                {date}: {count} review{count !== 1 ? 's' : ''}
              </div>
            </div>
          )
        })}
      </div>
    </div>
  )
}
