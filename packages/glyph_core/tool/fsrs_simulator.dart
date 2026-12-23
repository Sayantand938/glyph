/// Parameterized FSRS-7 daily-use simulator, shared by the diagnostics
/// tool (tool/fsrs_diagnostics.dart) and the test suite
/// (test/fsrs_simulation_test.dart).
///
/// Model: a reviewed card is passed with probability equal to its
/// current retrievability — the cold-recall sampling fsrs-rs's own
/// simulator uses. New cards pass with a configurable probability.
/// The user studies on a configurable fraction of days and reviews
/// every due card on study days; skipped days roll work forward.
library;

import 'dart:math';

import 'package:glyph_core/glyph_core.dart';

/// Policy and user-behavior knobs for one simulation run.
class SimConfig {
  const SimConfig({
    this.cardCount = 500,
    this.totalDays = 365,
    this.seed = 42,
    this.desiredRetention = 0.9,
    this.minIntervalDays = 1.0,
    this.studyProbability = 0.9,
    this.newCardPassProbability = 0.75,
    this.leechLimit,
    this.fuzz = false,
  });

  final int cardCount;
  final int totalDays;
  final int seed;
  final double desiredRetention;
  final double minIntervalDays;
  final double studyProbability;
  final double newCardPassProbability;

  /// Cards with at least this many lapses are suspended (not due).
  /// Null disables leech handling — the current Glyph policy.
  final int? leechLimit;

  /// Apply Anki-style fuzz to scheduled intervals (whole days within
  /// bounds). False schedules the exact floored interval.
  final bool fuzz;
}

/// Everything measured during one run.
class SimResult {
  SimResult({
    required this.totalReviews,
    required this.passCount,
    required this.studyDays,
    required this.reviewsPerDay,
    required this.meanRetrievability,
    required this.maxConsecutiveFails,
    required this.leechCount,
    required this.earlyIntervals,
    required this.lateIntervals,
    required this.sameDayViolations,
    required this.earlyFailViolations,
  });

  final int totalReviews;
  final int passCount;
  final int studyDays;
  final List<int> reviewsPerDay;
  final double meanRetrievability;
  final int maxConsecutiveFails;
  final int leechCount;
  final List<double> earlyIntervals;
  final List<double> lateIntervals;
  final int sameDayViolations;
  final int earlyFailViolations;

  double get passRate => passCount / totalReviews;
  double get meanReviewsPerStudyDay => totalReviews / studyDays;

  int maxDailyAfter(int day) =>
      reviewsPerDay.sublist(day).reduce((a, b) => a > b ? a : b);

  double meanDaily(int from, int to) {
    final window = reviewsPerDay.sublist(from, to);
    return window.reduce((a, b) => a + b) / window.length;
  }

  double medianInterval(List<double> values) {
    final sorted = List<double>.of(values)..sort();
    return sorted[sorted.length ~/ 2];
  }
}

SimResult simulate(SimConfig config) {
  final rng = Random(config.seed);
  final fsrs = Fsrs();

  final states = List<MemoryState?>.filled(config.cardCount, null);
  final dueDays = List<double>.filled(config.cardCount, 0);
  final lastReviewDays = List<int>.filled(config.cardCount, -1);
  final consecutiveFails = List<int>.filled(config.cardCount, 0);
  final lapses = List<int>.filled(config.cardCount, 0);

  var totalReviews = 0;
  var passCount = 0;
  var rSum = 0.0;
  var rCount = 0;
  var sameDayViolations = 0;
  var earlyFailViolations = 0;
  var maxConsecutiveFails = 0;
  final reviewsPerDay = List<int>.filled(config.totalDays, 0);
  final earlyIntervals = <double>[];
  final lateIntervals = <double>[];

  for (var day = 0; day < config.totalDays; day++) {
    if (rng.nextDouble() > config.studyProbability) continue;
    for (var c = 0; c < config.cardCount; c++) {
      if (dueDays[c] > day) continue;
      final leechLimit = config.leechLimit;
      if (leechLimit != null && lapses[c] >= leechLimit) continue;

      final isNew = states[c] == null;
      final elapsed =
          isNew ? 0.0 : (day - lastReviewDays[c]).toDouble();
      final retrievability = isNew
          ? 1.0
          : fsrs.currentRetrievability(states[c]!, elapsed);
      final passed = isNew
          ? rng.nextDouble() < config.newCardPassProbability
          : rng.nextDouble() < retrievability;
      final rating = passed ? 3 : 1;
      final next = isNew
          ? fsrs.initialState(rating)
          : fsrs.nextState(states[c]!, elapsed, rating);
      final raw = fsrs.nextInterval(next, config.desiredRetention);
      final floored =
          raw < config.minIntervalDays ? config.minIntervalDays : raw;
      final interval = config.fuzz
          ? fuzzInterval(
              floored,
              rng,
              minimum: config.minIntervalDays.toInt(),
            ).toDouble()
          : floored;
      final due = day + interval;

      if (due <= day) sameDayViolations++;
      if (!passed && due < day + 1) earlyFailViolations++;

      totalReviews++;
      reviewsPerDay[day]++;
      if (passed) {
        passCount++;
        consecutiveFails[c] = 0;
      } else {
        lapses[c]++;
        consecutiveFails[c]++;
        if (consecutiveFails[c] > maxConsecutiveFails) {
          maxConsecutiveFails = consecutiveFails[c];
        }
      }
      if (!isNew) {
        rSum += retrievability;
        rCount++;
      }
      if (day < 30) earlyIntervals.add(interval);
      if (day >= config.totalDays - 65) lateIntervals.add(interval);
      states[c] = next;
      lastReviewDays[c] = day;
      dueDays[c] = due;
    }
  }

  return SimResult(
    totalReviews: totalReviews,
    passCount: passCount,
    studyDays: reviewsPerDay.where((n) => n > 0).length,
    reviewsPerDay: reviewsPerDay,
    meanRetrievability: rSum / rCount,
    maxConsecutiveFails: maxConsecutiveFails,
    leechCount: lapses.where((n) => n >= 5).length,
    earlyIntervals: earlyIntervals,
    lateIntervals: lateIntervals,
    sameDayViolations: sameDayViolations,
    earlyFailViolations: earlyFailViolations,
  );
}

/// Diagnostic: retrievability 1 day after the n-th consecutive fail of
/// a new card — shows how deep the fail-churn hole goes.
List<double> retrievabilityAfterConsecutiveFails(int count) {
  final fsrs = Fsrs();
  var state = fsrs.initialState(1);
  final out = [fsrs.currentRetrievability(state, 1)];
  for (var i = 1; i < count; i++) {
    state = fsrs.nextState(state, 1, 1);
    out.add(fsrs.currentRetrievability(state, 1));
  }
  return out;
}
