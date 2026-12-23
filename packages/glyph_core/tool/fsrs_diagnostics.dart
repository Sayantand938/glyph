/// Runs the FSRS-7 daily-use simulation under several policy variants
/// and prints a comparison — the evidence base for deciding whether
/// Glyph's scheduling policy is usable for daily study.
///
/// Usage (from packages/glyph_core): dart run tool/fsrs_diagnostics.dart
library;

import 'dart:io';

import 'fsrs_simulator.dart';

void main() {
  stdout.writeln('R at 1 day after consecutive fails of a new card:');
  final r = retrievabilityAfterConsecutiveFails(8);
  for (var i = 0; i < r.length; i++) {
    stdout.writeln('  after fail #${i + 1}: R(1d) = ${r[i].toStringAsFixed(4)}');
  }
  stdout.writeln('');

  final variants = [
    ('A old policy, typical user', const SimConfig()),
    ('B old policy, ideal user',
        const SimConfig(studyProbability: 1.0, newCardPassProbability: 0.9)),
    ('C old + leech suspension at 8', const SimConfig(leechLimit: 8)),
    ('D old + leech 8, ideal user',
        const SimConfig(
            leechLimit: 8,
            studyProbability: 1.0,
            newCardPassProbability: 0.9)),
    ('E old + fuzz', const SimConfig(fuzz: true)),
    ('F ADOPTED: fuzz + leech 8', const SimConfig(fuzz: true, leechLimit: 8)),
    ('G ADOPTED, ideal user',
        const SimConfig(
            fuzz: true,
            leechLimit: 8,
            studyProbability: 1.0,
            newCardPassProbability: 0.9)),
  ];

  stdout.writeln(
      'variant                              meanR  pass%  rev/day  max/day  medLate  leeches  maxFailStreak');
  for (final (name, config) in variants) {
    final result = simulate(config);
    stdout.writeln(
      '${name.padRight(36)} '
      '${result.meanRetrievability.toStringAsFixed(3)}  '
      '${(result.passRate * 100).toStringAsFixed(1).padLeft(5)}  '
      '${result.meanReviewsPerStudyDay.toStringAsFixed(1).padLeft(7)}  '
      '${result.maxDailyAfter(60).toString().padLeft(7)}  '
      '${result.medianInterval(result.lateIntervals).toStringAsFixed(1).padLeft(7)}  '
      '${result.leechCount.toString().padLeft(7)}  '
      '${result.maxConsecutiveFails.toString().padLeft(13)}',
    );
    stdout.writeln(
        '  invariants: same-day=${result.sameDayViolations} '
        'early-fail=${result.earlyFailViolations} '
        'totalReviews=${result.totalReviews}');
  }
}
