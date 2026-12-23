/// Shared scheduler state for the Drift backend.
///
/// The FSRS scheduler is stateful: it carries the active weights
/// (defaults until optimized weights are loaded from settings) and an
/// RNG for due-date fuzzing. Multiple stores need it — deck stats
/// read the active FSRS parameters, study reviews schedule through
/// it, and FSRS optimization replaces it. This class owns that shared
/// state so the stores stay stateless.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../domain/card.dart';
import '../domain/fsrs.dart';
import 'database.dart' as db;

/// Holds the active [Scheduler] and lazily loads stored optimized
/// weights into it on first use.
class SchedulerState {
  SchedulerState(this._db);

  final db.GlyphDatabase _db;

  /// AppSettings keys (v6 schema).
  static const _fsrsWeightsKey = 'fsrs_weights';

  /// Fuzz needs an RNG; the production backend always provides one so
  /// due dates decorrelate (Anki-style). Rebuilt with the stored
  /// optimized weights once they are loaded (or after an optimization
  /// run).
  Scheduler _scheduler = Scheduler(random: math.Random());
  bool _weightsLoaded = false;

  /// The active scheduler — call [ensureWeightsLoaded] first when the
  /// FSRS parameters matter (scheduling, stats).
  Scheduler get scheduler => _scheduler;

  /// Replaces the scheduler with one using [weights] — called after
  /// an optimization run so new weights take effect immediately.
  void applyWeights(List<double> weights) {
    _scheduler = Scheduler(fsrs: Fsrs(weights), random: math.Random());
    _weightsLoaded = true;
  }

  /// Loads stored optimized weights into the scheduler, once. Called
  /// before every scheduling decision; after the first call it is a
  /// no-op.
  Future<void> ensureWeightsLoaded() async {
    if (_weightsLoaded) return;
    _weightsLoaded = true;
    final weights = await readStoredWeights();
    if (weights != null) {
      _scheduler = Scheduler(
        fsrs: Fsrs(weights),
        random: math.Random(),
      );
    }
  }

  /// Reads the stored optimized FSRS weights from app settings, or
  /// null when absent or corrupt.
  Future<List<double>?> readStoredWeights() async {
    final row = await (_db.select(_db.appSettings)
          ..where((t) => t.key.equals(_fsrsWeightsKey)))
        .getSingleOrNull();
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.value);
      if (decoded is List && decoded.length == 34) {
        return [for (final e in decoded) (e as num).toDouble()];
      }
    } on FormatException {
      // Corrupt settings row — fall back to defaults.
    }
    return null;
  }

  /// Persists optimized weights to app settings.
  Future<void> storeWeights(List<double> weights) async {
    await _db.into(_db.appSettings).insert(
          db.AppSettingsCompanion.insert(
            key: _fsrsWeightsKey,
            value: jsonEncode(weights),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }
}
