import { useTheme } from '../../ThemeContext'
import { cardClass } from './cardClass'

/// Retention rate + avg stability + total reviews stats.
export function RetentionStats({ stats }) {
  const theme = useTheme()
  return (
    <div className={`${cardClass(theme)} px-4 py-4`}>
      <p className="text-xs text-zinc-500 font-medium uppercase tracking-wider mb-3">
        Performance
      </p>
      <div className="flex flex-col gap-3">
        <div className="flex items-center justify-between">
          <span className="text-xs text-zinc-400">Retention</span>
          <span className={`text-sm font-bold tabular-nums ${
            stats.retentionRate >= 80 ? 'text-emerald-400'
            : stats.retentionRate >= 60 ? 'text-amber-400'
            : 'text-red-400'
          }`}>
            {stats.retentionRate.toFixed(0)}%
          </span>
        </div>
        {/* Retention progress bar */}
        <div className="h-1.5 rounded-full bg-zinc-800 overflow-hidden">
          <div
            className={`h-full rounded-full transition-all ${
              stats.retentionRate >= 80 ? 'bg-emerald-500'
              : stats.retentionRate >= 60 ? 'bg-amber-500'
              : 'bg-red-500'
            }`}
            style={{ width: `${Math.min(stats.retentionRate, 100)}%` }}
          />
        </div>
        <div className="flex items-center justify-between">
          <span className="text-xs text-zinc-400">Total reviews</span>
          <span className="text-sm font-medium text-zinc-300 tabular-nums">
            {stats.totalReviews}
          </span>
        </div>
        <div className="flex items-center justify-between">
          <span className="text-xs text-zinc-400">Avg stability</span>
          <span className="text-sm font-medium text-zinc-300 tabular-nums">
            {stats.avgStability.toFixed(1)}d
          </span>
        </div>
      </div>
    </div>
  )
}
