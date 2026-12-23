/// FSRS weights and optimization for the Drift backend.
library;

import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart';

import '../../application/api_failure.dart';
import '../../application/contract.dart';
import '../../domain/fsrs.dart';
import '../../domain/fsrs_optimizer.dart';
import '../database.dart' as db;
import '../scheduler_state.dart';

/// FSRS operations: review count, active weights, and optimization.
/// The optimizer is pure Dart — it runs in a background isolate so
/// the UI isolate stays responsive for the whole training run.
class FsrsStore {
  const FsrsStore(this._db, this._schedulerState);

  final db.GlyphDatabase _db;
  final SchedulerState _schedulerState;

  /// AppSettings key for the last optimization result metadata.
  static const _fsrsLastResultKey = 'fsrs_last_result';

  Future<int> getReviewCount() async {
    final countExp = _db.reviewLog.id.count();
    final query = _db.selectOnly(_db.reviewLog)..addColumns([countExp]);
    return (await query.getSingle()).read(countExp) ?? 0;
  }

  Future<List<double>> getFsrsWeights() async {
    final stored = await _schedulerState.readStoredWeights();
    return stored ?? List.of(fsrs7DefaultParameters);
  }

  Future<OptimizationResult> optimizeFsrs() async {
    final rows = await (_db.select(_db.reviewLog)
          ..orderBy([(t) => OrderingTerm.asc(t.reviewedAt)]))
        .get();
    if (rows.length < fsrsOptimizationMinReviews) {
      throw ApiFailure(
        409,
        'Need $fsrsOptimizationMinReviews reviews to optimize '
        '(have ${rows.length})',
        field: 'reviews',
      );
    }
    final records = [
      for (final r in rows)
        ReviewRecord(
          cardId: r.cardId,
          rating: r.rating,
          elapsedDays: r.elapsedDays,
          repsBefore: r.repsBefore,
          reviewedAtMs: r.reviewedAt.millisecondsSinceEpoch,
        ),
    ];
    final initial = await getFsrsWeights();

    final run = await Isolate.run(
      () => FsrsOptimizer.optimize(records, initialWeights: initial),
    );

    await _schedulerState.storeWeights(run.weights);
    final result = OptimizationResult(
      lossBefore: run.lossBefore,
      lossAfter: run.lossAfter,
      iterations: run.iterations,
      reviewCount: run.reviewCount,
      weights: run.weights,
    );
    await _db.into(_db.appSettings).insert(
          db.AppSettingsCompanion.insert(
            key: _fsrsLastResultKey,
            value: jsonEncode({
              'lossBefore': run.lossBefore,
              'lossAfter': run.lossAfter,
              'iterations': run.iterations,
              'reviewCount': run.reviewCount,
            }),
          ),
          mode: InsertMode.insertOrReplace,
        );

    // New weights take effect immediately.
    _schedulerState.applyWeights(run.weights);
    return result;
  }
}
