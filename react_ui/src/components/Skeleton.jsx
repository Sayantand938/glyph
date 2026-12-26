/// Skeleton loader components — pulsing placeholder blocks matching the OLED theme.
/// Use while data is loading instead of spinners for better perceived performance.

export function Skeleton({ className = '' }) {
  return (
    <div
      className={`animate-pulse rounded-md bg-zinc-800/60 ${className}`}
    />
  )
}

/// Skeleton for a stat card (number + label).
export function StatCardSkeleton() {
  return (
    <div className="flex flex-col items-center gap-2 px-3 py-4 rounded-lg border border-zinc-800 bg-zinc-900/50">
      <Skeleton className="h-8 w-12" />
      <Skeleton className="h-3 w-16" />
    </div>
  )
}

/// Skeleton row for the stat cards grid (5 cards).
export function StatCardsSkeleton() {
  return (
    <div className="grid grid-cols-5 gap-3">
      {Array.from({ length: 5 }).map((_, i) => (
        <StatCardSkeleton key={i} />
      ))}
    </div>
  )
}

/// Skeleton for an action button.
export function ActionButtonSkeleton() {
  return <Skeleton className="h-14 w-full rounded-lg" />
}

/// Skeleton for a chart panel.
export function ChartSkeleton({ height = 'h-32' }) {
  return (
    <div className="rounded-lg border border-zinc-800 bg-zinc-900/50 px-4 py-4">
      <Skeleton className="h-3 w-24 mb-3" />
      <Skeleton className={`w-full ${height}`} />
    </div>
  )
}

/// Skeleton for a note card in Browse page.
export function NoteCardSkeleton() {
  return (
    <div className="rounded-lg border border-zinc-800 bg-zinc-900/50 px-4 py-3">
      {/* Tags + badge row */}
      <div className="flex items-center gap-2 mb-3">
        <Skeleton className="h-5 w-16" />
        <Skeleton className="h-5 w-20" />
        <div className="flex-1" />
        <Skeleton className="h-5 w-14" />
      </div>
      {/* Question */}
      <Skeleton className="h-5 w-3/4 mb-3" />
      {/* Options */}
      <div className="flex flex-col gap-1.5">
        {Array.from({ length: 4 }).map((_, i) => (
          <Skeleton key={i} className="h-9 w-full" />
        ))}
      </div>
    </div>
  )
}

/// Skeleton list for Browse page.
export function NoteListSkeleton({ count = 3 }) {
  return (
    <div className="flex flex-col gap-3">
      {Array.from({ length: count }).map((_, i) => (
        <NoteCardSkeleton key={i} />
      ))}
    </div>
  )
}

/// Skeleton for the study page — question + options.
export function StudyCardSkeleton() {
  return (
    <div className="flex flex-col gap-4">
      {/* Tags */}
      <div className="flex gap-2">
        <Skeleton className="h-5 w-16" />
        <Skeleton className="h-5 w-20" />
      </div>
      {/* Question */}
      <Skeleton className="h-7 w-full" />
      <Skeleton className="h-7 w-2/3" />
      {/* Options */}
      <div className="flex flex-col gap-2 mt-2">
        {Array.from({ length: 4 }).map((_, i) => (
          <Skeleton key={i} className="h-14 w-full rounded-lg" />
        ))}
      </div>
    </div>
  )
}

/// Skeleton for deck table rows on home page.
export function DeckTableSkeleton({ rows = 5 }) {
  return (
    <div className="flex flex-col">
      {Array.from({ length: rows }).map((_, i) => (
        <div
          key={i}
          className="flex items-center gap-4 px-4 py-4 border-b border-zinc-800/40"
        >
          <Skeleton className="h-5 w-5 rounded" />
          <div className="flex-1">
            <Skeleton className="h-4 w-32 mb-1.5" />
            <Skeleton className="h-3 w-20" />
          </div>
          <Skeleton className="h-4 w-12" />
          <Skeleton className="h-4 w-12" />
          <Skeleton className="h-4 w-12" />
        </div>
      ))}
    </div>
  )
}

/// Full deck preview page skeleton.
export function DeckPreviewSkeleton() {
  return (
    <div className="flex flex-col gap-6">
      <StatCardsSkeleton />
      <div className="flex flex-col gap-3">
        <div className="grid grid-cols-2 gap-3">
          <ActionButtonSkeleton />
          <ActionButtonSkeleton />
        </div>
        <div className="grid grid-cols-2 gap-3">
          <ActionButtonSkeleton />
          <ActionButtonSkeleton />
        </div>
      </div>
      <div className="grid grid-cols-2 gap-4">
        <ChartSkeleton height="h-28" />
        <ChartSkeleton height="h-28" />
      </div>
      <ChartSkeleton height="h-24" />
      <ChartSkeleton height="h-24" />
    </div>
  )
}
