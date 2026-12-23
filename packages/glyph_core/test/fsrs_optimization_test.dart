import 'dart:io';

import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

/// End-to-end tests of the FSRS optimization contract against the
/// real Drift backend: the review-count gate, weight persistence in
/// AppSettings, and the background-isolate training run.
///
/// The training data is degenerate on purpose (every review is a
/// same-day Good): retrievability at t=0 is ~1, so the loss sits at
/// its minimum and the run stops after one iteration — the gate,
/// persistence and result shape are what this test verifies. Training
/// quality itself is proven in fsrs_optimizer_test.dart.
void main() {
  late Directory dir;
  late String path;
  late GlyphBackend backend;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('glyph_fsrs_opt');
    path = '${dir.path}/opt.sqlite';
    backend = openGlyphBackend(path);
  });

  tearDown(() async {
    await backend.close();
    await dir.delete(recursive: true);
  });

  /// Seeds [count] review_log rows straight through SQL (the same
  /// second-connection trick the review persistence tests use):
  /// round-robin across [cards] cards, all same-day Good reviews.
  void seedReviews(int count, {int cards = 100}) {
    final raw = sqlite3.open(path);
    addTearDown(raw.dispose);
    raw.execute('BEGIN');
    final stmt = raw.prepare(
      'INSERT INTO review_log '
      '(card_id, rating, reviewed_at, elapsed_days, reps_before) '
      'VALUES (?, 3, ?, 0, ?)',
    );
    var clock = 1700000000;
    for (var i = 0; i < count; i++) {
      stmt.execute([(i % cards) + 1, clock++, i ~/ cards]);
    }
    raw.execute('COMMIT');
  }

  test('gate: optimization refused below the review threshold', () async {
    final deck = await backend.createDeck('Spanish');
    await backend.createNote(
      deck.id,
      const NoteInput(
        question: 'Q?',
        option1: 'a',
        option2: 'b',
        option3: 'c',
        option4: 'd',
        answer: 1,
        explanation: '',
        tags: '',
      ),
    );
    // One real review through the contract — far below the gate.
    final cardId = (await backend.listDueCards(deck.id)).items.single.card.id;
    await backend.reviewCard(cardId, ReviewGrade.pass);

    expect(await backend.getReviewCount(), 1);
    expect(
      () => backend.optimizeFsrs(),
      throwsA(
        isA<ApiFailure>()
            .having((f) => f.statusCode, 'statusCode', 409)
            .having((f) => f.field, 'field', 'reviews'),
      ),
    );
  });

  test('defaults: no stored weights means FSRS-7 defaults', () async {
    expect(await backend.getReviewCount(), 0);
    expect(await backend.getFsrsWeights(), fsrs7DefaultParameters);
  });

  test('at the threshold: trains, persists, and reports the result', () async {
    // Real cards so the review_log foreign keys hold.
    final deck = await backend.createDeck('Spanish');
    for (var i = 0; i < 100; i++) {
      await backend.createNote(
        deck.id,
        NoteInput(
          question: 'Q$i?',
          option1: 'a',
          option2: 'b',
          option3: 'c',
          option4: 'd',
          answer: 1,
          explanation: '',
          tags: '',
        ),
      );
    }
    seedReviews(fsrsOptimizationMinReviews, cards: 100);

    expect(await backend.getReviewCount(), fsrsOptimizationMinReviews);

    final result = await backend.optimizeFsrs();
    expect(result.reviewCount, fsrsOptimizationMinReviews);
    expect(result.iterations, greaterThanOrEqualTo(1));
    expect(result.lossAfter, lessThanOrEqualTo(result.lossBefore));
    expect(result.weights, hasLength(34));

    // Weights persisted to AppSettings and served back.
    final stored = await backend.getFsrsWeights();
    expect(stored, hasLength(34));
    expect(stored, result.weights);

    // The last-run metadata row is stored for the settings display.
    final raw = sqlite3.open(path);
    addTearDown(raw.dispose);
    final rows = raw.select(
      "SELECT key FROM app_settings WHERE key IN "
      "('fsrs_weights', 'fsrs_last_result')",
    );
    expect(rows.map((r) => r['key']).toSet(), {
      'fsrs_weights',
      'fsrs_last_result',
    });
  });
}
