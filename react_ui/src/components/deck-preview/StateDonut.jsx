import { cardClass } from './cardClass'

/// Donut chart showing card state distribution (New / Learning / Mature).
/// Segment colors are chart tokens (see base.css @theme) — intentionally
/// non-terminal, shared with the Flutter charts.
export function StateDonut({ stats }) {
  const total = stats.total || 1
  const segments = [
    { label: 'New', value: stats.newCount, color: '#3B82F6' },
    { label: 'Learning', value: stats.learningCount, color: '#FBBF24' },
    { label: 'Mature', value: stats.reviewCount, color: '#10B981' },
  ].filter((s) => s.value > 0)

  const radius = 40
  const circumference = 2 * Math.PI * radius
  let offset = 0

  return (
    <div className={`${cardClass()} px-4 py-4`}>
      <p className="text-xs text-term-green font-medium uppercase tracking-wider mb-3">
        Card States
      </p>
      <div className="flex items-center gap-4">
        <svg width="100" height="100" viewBox="0 0 100 100" className="shrink-0">
          <circle
            cx="50" cy="50" r={radius}
            fill="none" stroke="#27272A" strokeWidth="12"
          />
          {segments.map((seg) => {
            const fraction = seg.value / total
            const dash = fraction * circumference
            const el = (
              <circle
                key={seg.label}
                cx="50" cy="50" r={radius}
                fill="none"
                stroke={seg.color}
                strokeWidth="12"
                strokeDasharray={`${dash} ${circumference - dash}`}
                strokeDashoffset={-offset}
                transform="rotate(-90 50 50)"
              />
            )
            offset += dash
            return el
          })}
          <text
            x="50" y="50"
            textAnchor="middle"
            dominantBaseline="central"
            className="fill-white text-lg font-bold"
          >
            {stats.total}
          </text>
        </svg>
        <div className="flex flex-col gap-1.5">
          {segments.map((seg) => (
            <div key={seg.label} className="flex items-center gap-2">
              <span
                className="w-2.5 h-2.5 rounded-full shrink-0"
                style={{ backgroundColor: seg.color }}
              />
              <span className="text-xs text-term-green">
                {seg.label} <span className="text-term-green font-medium tabular-nums">{seg.value}</span>
              </span>
            </div>
          ))}
        </div>
      </div>
    </div>
  )
}
