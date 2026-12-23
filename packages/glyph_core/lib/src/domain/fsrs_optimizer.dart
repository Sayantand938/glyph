/// FSRS-7 parameter optimization — pure math, no I/O.
///
/// Trains the 34 FSRS-7 weights against a review history by minimizing
/// the mean binary cross-entropy between predicted retrievability and
/// actual recall (rating > 1), the same objective fsrs-rs's optimizer
/// uses. The optimizer is deliberately simple and dependency-free:
/// Adam with forward finite-difference gradients, early stopping on
/// convergence, and a divergence guard that reverts to the last good
/// weights. It runs anywhere pure Dart runs — including a background
/// isolate spawned by the infrastructure layer.
library;

import 'dart:math' as math;

import 'fsrs.dart';

/// One review event, as replayed by the optimizer. The infrastructure
/// layer maps its storage rows onto this shape.
class ReviewRecord {
  const ReviewRecord({
    required this.cardId,
    required this.rating,
    required this.elapsedDays,
    required this.repsBefore,
    required this.reviewedAtMs,
  });

  final int cardId;

  /// FSRS rating 1–4 (Again/Hard/Good/Easy).
  final int rating;

  /// Days since this card's previous review (0 for the first review).
  final double elapsedDays;

  /// How many reviews this card had before this one; 0 marks the
  /// first review, which initializes the memory state and contributes
  /// no loss sample (there is no prior state to predict from).
  final int repsBefore;

  /// UTC milliseconds — used only to order a card's reviews.
  final int reviewedAtMs;
}

/// The outcome of one optimization run.
class OptimizationRun {
  const OptimizationRun({
    required this.weights,
    required this.lossBefore,
    required this.lossAfter,
    required this.iterations,
    required this.reviewCount,
  });

  /// The trained 34 FSRS-7 weights.
  final List<double> weights;
  final double lossBefore;
  final double lossAfter;
  final int iterations;

  /// Total review events the run was trained on (the gate counts
  /// these, including first reviews).
  final int reviewCount;
}

/// Trains FSRS-7 weights on [records]. Pure computation; safe to run
/// in a background isolate.
///
/// [initialWeights] warm-starts the search (pass the currently stored
/// weights to refine them; defaults to the FSRS-7 defaults). The run
/// stops early when an iteration improves the loss by less than
/// [minRelativeImprovement] relative, or when an iteration would make
/// the loss worse (the step is reverted and the run ends).
///
/// The default [learningRate] is deliberately small: Adam's normalized
/// step moves every one of the 34 weights by roughly [learningRate]
/// each iteration, so larger rates overshoot in 34 dimensions and
/// trip the divergence guard on the first step.
class FsrsOptimizer {
  /// Optimizes [records] and returns the trained weights with the
  /// loss trace. Records may arrive in any order; they are grouped by
  /// card and sorted by [ReviewRecord.reviewedAtMs] internally.
  static OptimizationRun optimize(
    List<ReviewRecord> records, {
    List<double>? initialWeights,
    int maxIterations = 100,
    double learningRate = 0.005,
    double minRelativeImprovement = 1e-6,
  }) {
    if (records.isEmpty) {
      throw ArgumentError.value(
        records,
        'records',
        'optimization needs at least one review',
      );
    }
    final byCard = _groupByCard(records);
    var w = List<double>.of(initialWeights ?? fsrs7DefaultParameters);
    if (w.length != 34) {
      throw ArgumentError.value(
        initialWeights,
        'initialWeights',
        'FSRS-7 needs exactly 34 parameters',
      );
    }

    var loss = _computeLoss(w, byCard);
    final lossBefore = loss;
    final m = List<double>.filled(34, 0);
    final v = List<double>.filled(34, 0);
    var iterations = 0;

    for (var iter = 1; iter <= maxIterations; iter++) {
      // Forward finite-difference gradient: 35 loss evaluations.
      final gradient = List<double>.filled(34, 0);
      for (var i = 0; i < 34; i++) {
        final eps = 1e-4 * (w[i].abs() + 1);
        final perturbed = List<double>.of(w)..[i] = w[i] + eps;
        gradient[i] = (_computeLoss(perturbed, byCard) - loss) / eps;
      }

      // Adam update.
      final beta1Pow = math.pow(0.9, iter).toDouble();
      final beta2Pow = math.pow(0.999, iter).toDouble();
      final candidate = List<double>.of(w);
      for (var i = 0; i < 34; i++) {
        m[i] = 0.9 * m[i] + 0.1 * gradient[i];
        v[i] = 0.999 * v[i] + 0.001 * gradient[i] * gradient[i];
        final mHat = m[i] / (1 - beta1Pow);
        final vHat = v[i] / (1 - beta2Pow);
        candidate[i] =
            w[i] - learningRate * mHat / (math.sqrt(vHat) + 1e-8);
      }
      final clamped = _clampWeights(candidate, fallback: w);
      final newLoss = _computeLoss(clamped, byCard);
      iterations = iter;

      if (!newLoss.isFinite || newLoss > loss) {
        // Divergence guard: keep the last good weights.
        break;
      }
      final improvement = loss - newLoss;
      w = clamped;
      loss = newLoss;
      if (improvement <= minRelativeImprovement * loss.abs().clamp(1e-12, double.infinity)) {
        break;
      }
    }

    return OptimizationRun(
      weights: List.unmodifiable(w),
      lossBefore: lossBefore,
      lossAfter: loss,
      iterations: iterations,
      reviewCount: records.length,
    );
  }

  /// Mean binary cross-entropy of retrievability predictions over
  /// every non-first review. First reviews initialize state and
  /// contribute no sample.
  static double _computeLoss(
    List<double> w,
    List<List<ReviewRecord>> byCard,
  ) {
    final fsrs = Fsrs(w);
    var total = 0.0;
    var samples = 0;
    for (final records in byCard) {
      MemoryState? state;
      for (final r in records) {
        if (state != null) {
          final p = fsrs
              .currentRetrievability(state, r.elapsedDays)
              .clamp(1e-7, 1 - 1e-7);
          final y = r.rating > 1 ? 1.0 : 0.0;
          total += -(y * math.log(p) + (1 - y) * math.log(1 - p));
          samples++;
        }
        state = state == null
            ? fsrs.initialState(r.rating)
            : fsrs.nextState(state, r.elapsedDays, r.rating);
      }
    }
    return samples == 0 ? 0 : total / samples;
  }

  /// Groups records by card, each group sorted by review time.
  static List<List<ReviewRecord>> _groupByCard(List<ReviewRecord> records) {
    final groups = <int, List<ReviewRecord>>{};
    for (final r in records) {
      groups.putIfAbsent(r.cardId, () => []).add(r);
    }
    return [
      for (final entry in groups.entries)
        entry.value
          ..sort((a, b) => a.reviewedAtMs.compareTo(b.reviewedAtMs)),
    ];
  }

  /// Coarse bounds keeping the search in sane FSRS territory.
  /// Initial stabilities (w[0..3]) stay positive and within the
  /// scheduler's own stability range; every other weight stays in
  /// [-15, 15]. Non-finite values fall back to the previous weight.
  static List<double> _clampWeights(
    List<double> candidate, {
    required List<double> fallback,
  }) {
    return [
      for (var i = 0; i < 34; i++) _clampOne(candidate[i], i, fallback[i]),
    ];
  }

  static double _clampOne(double value, int index, double fallback) {
    if (!value.isFinite) return fallback;
    if (index <= 3) return value.clamp(0.0001, 36500);
    return value.clamp(-15, 15);
  }
}
