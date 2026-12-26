import { cardClass } from './cardClass'

/// Retention rate + avg stability + total reviews stats.
export function RetentionStats({ stats }) {
  return (
    <div className={`${cardClass()} px-4 py-4`}>
      <p className="text-xs text-term-green font-medium uppercase tracking-wider mb-3">
        Performance
      </p>
      <div className="flex flex-col gap-3">
        <div className="flex items-center justify-between">
          <span className="text-xs text-term-green">Retention</span>
          <span className={`text-sm font-bold tabular-nums ${
            stats.retentionRate >= 60 ? 'text-term-green' : 'text-term-red'
          }`}>
            {stats.retentionRate.toFixed(0)}%
          </span>
        </div>
        {/* Retention progress bar — fill uses chart colors (shared with Flutter) */}
        <div className="h-1.5 rounded-full bg-term-surface overflow-hidden">
          <div
            className={`h-full rounded-full transition-all ${
              stats.retentionRate >= 80 ? 'bg-chart-mature'
              : stats.retentionRate >= 60 ? 'bg-chart-amber'
              : 'bg-chart-red'
            }`}
            style={{ width: `${Math.min(stats.retentionRate, 100)}%` }}
          />
        </div>
        <div className="flex items-center justify-between">
          <span className="text-xs text-term-green">Total reviews</span>
          <span className="text-sm font-medium text-term-green tabular-nums">
            {stats.totalReviews}
          </span>
        </div>
        <div className="flex items-center justify-between">
          <span className="text-xs text-term-green">Avg stability</span>
          <span className="text-sm font-medium text-term-green tabular-nums">
            {stats.avgStability.toFixed(1)}d
          </span>
        </div>
      </div>
    </div>
  )
}
