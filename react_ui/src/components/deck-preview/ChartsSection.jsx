import { StateDonut } from './StateDonut'
import { RetentionStats } from './RetentionStats'
import { ReviewsBarChart } from './ReviewsBarChart'
import { DueForecastChart } from './DueForecastChart'

/// Charts section: state donut, retention stats, reviews bar, due forecast.
export function ChartsSection({ stats }) {
  return (
    <div className="flex flex-col gap-4">
      <div className="grid grid-cols-2 gap-4">
        <StateDonut stats={stats} />
        <RetentionStats stats={stats} />
      </div>
      <ReviewsBarChart data={stats.reviewsPerDay} />
      <DueForecastChart data={stats.dueForecast} />
    </div>
  )
}
