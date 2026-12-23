import 'package:glyph_core/glyph_core.dart';
import 'package:test/test.dart';

import '../tool/fsrs_simulator.dart';

/// Daily-use simulation of Glyph's FSRS-7 scheduling policy over
/// 500 cards x 365 days (seeded RNG, deterministic).
///
/// This test asserts the HARD policy invariants — they must hold under
/// every user behavior and every policy variant:
///   1. no card is ever rescheduled for the same day (1-day floor),
///   2. a failed card never returns before tomorrow.
///
/// Usability metrics (mean retrievability vs the 0.9 target, workload
/// spikes, leech churn) are PRINTED as a report and compared across
/// policy variants by tool/fsrs_diagnostics.dart. Whether those
/// metrics are good enough — and which policy fixes to adopt (fuzz,
/// leech suspension) — is a product decision tracked with the user,
/// so they are deliberately not asserted here yet.
void main() {
  test('500 cards over 365 days: policy invariants hold', () {
    final result = simulate(const SimConfig());

    print('--- FSRS-7 daily-use simulation: 500 cards, 365 days ---');
    print('total reviews:        ${result.totalReviews} '
        '(${result.passCount} pass / ${result.totalReviews - result.passCount} fail)');
    print('study days:           ${result.studyDays} / 365');
    print('mean reviews/study day: ${result.meanReviewsPerStudyDay.toStringAsFixed(1)}');
    print('max reviews in a day (after day 60): ${result.maxDailyAfter(60)}');
    print('mean daily reviews day 60-120:  ${result.meanDaily(60, 120).toStringAsFixed(1)}');
    print('mean daily reviews day 300-365: ${result.meanDaily(300, 365).toStringAsFixed(1)}');
    print('mean retrievability at review:  ${result.meanRetrievability.toStringAsFixed(4)} (target 0.9)');
    print('observed pass rate:             ${result.passRate.toStringAsFixed(4)}');
    print('median interval, first 30 days: ${result.medianInterval(result.earlyIntervals).toStringAsFixed(2)} d');
    print('median interval, last 65 days:  ${result.medianInterval(result.lateIntervals).toStringAsFixed(2)} d');
    print('max consecutive fails on one card: ${result.maxConsecutiveFails}');
    print('cards with 5+ lapses (leeches): ${result.leechCount}');

    expect(result.sameDayViolations, 0,
        reason: 'no card may be rescheduled for the same day');
    expect(result.earlyFailViolations, 0,
        reason: 'a failed card must return no earlier than tomorrow');
    expect(result.totalReviews, greaterThan(0));
    expect(result.studyDays, greaterThan(300));
  });

  test('invariants hold for an ideal user too (studies every day)', () {
    final result = simulate(
      const SimConfig(studyProbability: 1.0, newCardPassProbability: 0.9),
    );
    expect(result.sameDayViolations, 0);
    expect(result.earlyFailViolations, 0);
  });

  test('R one day after a fail starts near 0.5 and decays — churn evidence', () {
    // Documents why failed cards leech under the 1-day floor: the
    // card comes back tomorrow with only ~50% recall probability, and
    // each further fail lowers it more.
    final r = retrievabilityAfterConsecutiveFails(5);
    expect(r[0], inInclusiveRange(0.4, 0.6));
    expect(r[4], lessThan(r[0]));
    expect(r[4], greaterThan(0.1));
  });

  test('ADOPTED policy (fuzz + leech 8) meets the daily-use gates', () {
    // The policy the app ships: Anki-style fuzz on scheduled intervals
    // + leech suspension at CardRules.leechLimit lapses. Gates derived
    // from the policy's guarantees, verified against the seeded run.
    final result = simulate(
      const SimConfig(fuzz: true, leechLimit: CardRules.leechLimit),
    );

    print('--- ADOPTED policy: fuzz + leech ${CardRules.leechLimit} ---');
    print('mean retrievability at review: ${result.meanRetrievability.toStringAsFixed(4)} (target 0.9)');
    print('max reviews in a day (after day 60): ${result.maxDailyAfter(60)}');
    print('median interval, last 65 days: ${result.medianInterval(result.lateIntervals).toStringAsFixed(1)} d');
    print('max consecutive fails: ${result.maxConsecutiveFails}');

    // Hard invariants still hold.
    expect(result.sameDayViolations, 0);
    expect(result.earlyFailViolations, 0);

    // Retention stays near the 0.9 target (the cold-recall model reads
    // slightly under: skipped days and next-morning reviews lower it).
    expect(result.meanRetrievability, inInclusiveRange(0.80, 0.95));

    // Fuzz decorrelates due dates: no day demands more than a fifth
    // of the deck (the old policy spiked to 312/500).
    expect(result.maxDailyAfter(60), lessThanOrEqualTo(500 ~/ 5));

    // Intervals grow with successful reps (old policy median: 11 d).
    expect(result.medianInterval(result.lateIntervals),
        greaterThan(2 * 4.7777247));

    // Leech suspension caps fail streaks at the limit (old policy: 58).
    expect(result.maxConsecutiveFails,
        lessThanOrEqualTo(CardRules.leechLimit));
  });
}
