import { useTheme } from '../../ThemeContext'
import { cardClass } from './cardClass'

/// Bar chart: due forecast (next 7 days).
export function DueForecastChart({ data }) {
  const theme = useTheme()
  const entries = Object.entries(data || {})
  const max = Math.max(...entries.map(([, v]) => v), 1)
  const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']

  return (
    <div className={`${cardClass(theme)} px-4 py-4`}>
      <p className="text-xs text-zinc-500 font-medium uppercase tracking-wider mb-3">
        Due Forecast · Next 7 days
      </p>
      <div className="flex items-end gap-2 h-24">
        {entries.map(([date, count]) => {
          const d = new Date(date + 'T00:00:00')
          const dayLabel = dayNames[d.getDay()]
          const height = max > 0 ? (count / max) * 100 : 0
          const isToday = date === entries[0]?.[0]
          return (
            <div key={date} className="flex-1 flex flex-col items-center gap-1 group relative">
              <span className="text-[10px] text-zinc-400 tabular-nums font-medium">
                {count > 0 ? count : ''}
              </span>
              <div
                className={`w-full rounded-t-sm transition-colors min-h-[2px] ${
                  isToday ? 'bg-emerald-500/80' : 'bg-emerald-500/40'
                } group-hover:bg-emerald-400`}
                style={{ height: `${Math.max(height, 2)}%` }}
              />
              <span className={`text-[9px] tabular-nums ${isToday ? 'text-emerald-400 font-medium' : 'text-zinc-600'}`}>
                {dayLabel}
              </span>
            </div>
          )
        })}
      </div>
    </div>
  )
}
