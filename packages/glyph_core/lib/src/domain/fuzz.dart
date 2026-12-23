/// Review fuzz — ported from Anki (rslib/src/scheduler/states/fuzz.rs).
///
/// Fuzz randomizes the scheduled interval within bounds so cards
/// reviewed together do not stay due together forever (without it,
/// identical intervals cluster into workload spikes). Intervals below
/// 2.5 days are never fuzzed — a failed card floored at 1 day always
/// comes back exactly tomorrow.
///
/// Verified against Anki's own test vectors (see test/fuzz_test.dart):
/// interval 7 -> bounds 5..9, 17 -> 14..20, 37 -> 33..41.
library;

import 'dart:math' as math;

/// Anki's FUZZ_RANGES: [start, end, factor].
const List<(double, double, double)> _fuzzRanges = [
  (2.5, 7.0, 0.15),
  (7.0, 20.0, 0.10),
  (20.0, double.infinity, 0.05),
];

/// The maximum scheduled interval in days (FSRS S_MAX, Anki's default
/// maximum review interval).
const int maxFuzzIntervalDays = 36500;

/// The amount of fuzz applied in both directions: 1 day plus the
/// factored days in each range. Zero below 2.5 days.
double fuzzDelta(double interval) {
  if (interval < 2.5) return 0;
  var delta = 1.0;
  for (final (start, end, factor) in _fuzzRanges) {
    final span = math.min(interval, end) - start;
    if (span > 0) delta += factor * span;
  }
  return delta;
}

/// The inclusive whole-day bounds fuzz may pick from, before clamping.
(int, int) fuzzBounds(double interval) {
  final delta = fuzzDelta(interval);
  return (
    (interval - delta).round(),
    (interval + delta).round(),
  );
}

/// The fuzz bounds clamped to [minimum, maximum], with Anki's rule
/// that a degenerate bound above 2 days gets one day of room.
(int, int) constrainedFuzzBounds(
  double interval,
  int minimum,
  int maximum,
) {
  final min = minimum < maximum ? minimum : maximum;
  final clamped = interval.clamp(min.toDouble(), maximum.toDouble());
  var (lower, upper) = fuzzBounds(clamped);
  lower = lower.clamp(min, maximum);
  upper = upper.clamp(min, maximum);
  if (upper == lower && upper > 2 && upper < maximum) {
    upper = lower + 1;
  }
  return (lower, upper);
}

/// Picks the fuzzed interval in whole days, uniform over the clamped
/// bounds — equivalent to Anki's `lower + factor * (1 + upper - lower)`
/// floored with a uniform factor in [0, 1).
int fuzzInterval(
  double interval,
  math.Random random, {
  int minimum = 1,
  int maximum = maxFuzzIntervalDays,
}) {
  final (lower, upper) = constrainedFuzzBounds(interval, minimum, maximum);
  return lower + random.nextInt(upper - lower + 1);
}
