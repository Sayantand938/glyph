import 'dart:math' as math;

import 'package:glyph_core/glyph_core.dart';
import 'package:test/test.dart';

/// Generates a synthetic review history by simulating cards under a
/// ground-truth FSRS: each follow-up review's rating is sampled from
/// the model's own retrievability (recall → Good/Hard/Easy, forget →
/// Again). Data generated this way is (near-)optimally explained by
/// the ground-truth weights, so the loss there is near-minimal.
List<ReviewRecord> generateHistory(
  List<double> truth, {
  int cards = 200,
  int seed = 42,
}) {
  final random = math.Random(seed);
  final fsrs = Fsrs(truth);
  final records = <ReviewRecord>[];
  var clock = 1700000000000;
  for (var c = 1; c <= cards; c++) {
    // First review: new cards are mostly passed.
    var rating = random.nextDouble() < 0.9 ? 3 : 1;
    var state = fsrs.initialState(rating);
    records.add(
      ReviewRecord(
        cardId: c,
        rating: rating,
        elapsedDays: 0,
        repsBefore: 0,
        reviewedAtMs: clock,
      ),
    );
    clock += 3600000;
    final followUps = 5 + random.nextInt(10);
    for (var i = 0; i < followUps; i++) {
      final elapsed = 1 + random.nextInt(30);
      final p = fsrs.currentRetrievability(state, elapsed.toDouble());
      final recall = random.nextDouble() < p;
      if (recall) {
        final roll = random.nextDouble();
        rating = roll < 0.7 ? 3 : (roll < 0.9 ? 2 : 4);
      } else {
        rating = 1;
      }
      records.add(
        ReviewRecord(
          cardId: c,
          rating: rating,
          elapsedDays: elapsed.toDouble(),
          repsBefore: i + 1,
          reviewedAtMs: clock,
        ),
      );
      clock += 3600000;
      state = fsrs.nextState(state, elapsed.toDouble(), rating);
    }
  }
  return records;
}

void main() {
  test('rejects an empty history', () {
    expect(
      () => FsrsOptimizer.optimize([]),
      throwsArgumentError,
    );
  });

  test('ground-truth weights explain their own history best', () {
    final truth = List<double>.of(fsrs7DefaultParameters);
    final records = generateHistory(truth);

    // Perturbed starting point: initial stabilities doubled.
    final perturbed = List<double>.of(truth);
    for (var i = 0; i < 4; i++) {
      perturbed[i] = perturbed[i] * 2;
    }

    final atTruth = FsrsOptimizer.optimize(
      records,
      initialWeights: truth,
      maxIterations: 1,
    );
    final atPerturbed = FsrsOptimizer.optimize(
      records,
      initialWeights: perturbed,
      maxIterations: 1,
    );

    expect(atTruth.lossBefore, lessThan(atPerturbed.lossBefore));
  });

  test('training reduces the loss from a perturbed start', () {
    final truth = List<double>.of(fsrs7DefaultParameters);
    final records = generateHistory(truth);

    final perturbed = List<double>.of(truth);
    for (var i = 0; i < 4; i++) {
      perturbed[i] = perturbed[i] * 2;
    }

    final run = FsrsOptimizer.optimize(
      records,
      initialWeights: perturbed,
      maxIterations: 40,
    );

    expect(run.weights, hasLength(34));
    expect(run.reviewCount, records.length);
    expect(run.iterations, greaterThanOrEqualTo(1));
    expect(run.lossAfter, lessThan(run.lossBefore));
    // Trained weights stay finite and inside the coarse bounds.
    for (var i = 0; i < 34; i++) {
      expect(run.weights[i].isFinite, isTrue);
      if (i <= 3) {
        expect(run.weights[i], inInclusiveRange(0.0001, 36500));
      } else {
        expect(run.weights[i], inInclusiveRange(-15, 15));
      }
    }
  });

  test('record order does not affect the loss', () {
    final truth = List<double>.of(fsrs7DefaultParameters);
    final records = generateHistory(truth, cards: 50);
    final shuffled = List<ReviewRecord>.of(records)
      ..shuffle(math.Random(7));

    final ordered = FsrsOptimizer.optimize(
      records,
      initialWeights: truth,
      maxIterations: 1,
    );
    final unordered = FsrsOptimizer.optimize(
      shuffled,
      initialWeights: truth,
      maxIterations: 1,
    );

    expect(
      (ordered.lossBefore - unordered.lossBefore).abs(),
      lessThan(1e-12),
    );
  });

  test('first reviews alone contribute no loss samples', () {
    final records = [
      for (var c = 1; c <= 10; c++)
        ReviewRecord(
          cardId: c,
          rating: 3,
          elapsedDays: 0,
          repsBefore: 0,
          reviewedAtMs: 1700000000000 + c,
        ),
    ];
    final run = FsrsOptimizer.optimize(records, maxIterations: 10);
    expect(run.lossBefore, 0);
    expect(run.lossAfter, 0);
    expect(run.iterations, 1);
  });
}
