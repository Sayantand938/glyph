import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/src/infrastructure/database.dart' as db;
import 'package:glyph_core/src/infrastructure/drift_glyph_backend.dart';
import 'package:test/test.dart';

/// Expanded deck statistics against the real Drift backend: phase
/// classification, due/scheduled counts, FSRS averages, review-log
/// windows, retention, suspension and flag distribution.
void main() {
  late db.GlyphDatabase database;
  late DriftGlyphBackend backend;

  setUp(() async {
    database = db.GlyphDatabase(NativeDatabase.memory());
    backend = DriftGlyphBackend(database);
  });

  tearDown(() async {
    await backend.close();
  });

  NoteInput input(String question) => NoteInput(
        question: question,
        option1: '1',
        option2: '2',
        option3: '3',
        option4: '4',
        answer: 1,
        explanation: '',
        tags: '',
      );

  Card card({
    int reps = 0,
    int lapses = 0,
    double stability = 0,
  }) =>
      Card(
        id: 1,
        noteId: 1,
        deckId: 1,
        createdAt: DateTime.utc(2026),
        stability: stability,
        difficulty: 5,
        stabilityFast: stability,
        due: DateTime.utc(2026),
        reps: reps,
        lapses: lapses,
        lastReview: reps == 0 ? null : DateTime.utc(2026),
      );

  group('classifyCardPhase', () {
    test('new cards are new regardless of log state', () {
      expect(
        classifyCardPhase(card(), lastGradeFail: false),
        CardPhase.newCard,
      );
      expect(
        classifyCardPhase(card(), lastGradeFail: true),
        CardPhase.newCard,
      );
    });

    test('all-fail history is learning, fail-after-pass is relearning', () {
      expect(
        classifyCardPhase(card(reps: 1, lapses: 1), lastGradeFail: true),
        CardPhase.learning,
      );
      expect(
        classifyCardPhase(card(reps: 3, lapses: 3), lastGradeFail: true),
        CardPhase.learning,
      );
      expect(
        classifyCardPhase(card(reps: 2, lapses: 1), lastGradeFail: true),
        CardPhase.relearning,
      );
    });

    test('pass path splits on the minimum-interval stability', () {
      expect(
        classifyCardPhase(
          card(reps: 1, stability: 3.9),
          lastGradeFail: false,
        ),
        CardPhase.review,
      );
      expect(
        classifyCardPhase(
          card(reps: 2, stability: 0.5),
          lastGradeFail: false,
        ),
        CardPhase.learning,
      );
    });
  });

  test('empty deck: zeros and nulls', () async {
    final deck = await backend.createDeck('Empty');
    final stats = await backend.getDeckStats(deck.id);

    expect(stats.totalNotes, 0);
    expect(stats.totalCards, 0);
    expect(stats.newCount, 0);
    expect(stats.learningCount, 0);
    expect(stats.reviewCount, 0);
    expect(stats.relearningCount, 0);
    expect(stats.dueTodayCount, 0);
    expect(stats.nextDueAt, isNull);
    expect(stats.avgStability, isNull);
    expect(stats.avgDifficulty, isNull);
    expect(stats.avgRetrievability, isNull);
    expect(stats.reviewsLast7Days, 0);
    expect(stats.reviewsLast30Days, 0);
    expect(stats.retentionRate, isNull);
    expect(stats.suspendedCount, 0);
    expect(stats.leechCount, 0);
    expect(stats.flagCounts[CardFlag.none], 0);
    expect(stats.flagCounts[CardFlag.red], 0);
  });

  test('unknown deck: 404', () async {
    expect(
      () => backend.getDeckStats(999),
      throwsA(
        isA<ApiFailure>()
            .having((f) => f.statusCode, 'status', 404)
            .having((f) => f.field, 'field', 'deckId'),
      ),
    );
  });

  test('populated deck: full stats breakdown', () async {
    final deck = await backend.createDeck('Spanish');
    for (var i = 1; i <= 4; i++) {
      await backend.createNote(deck.id, input('Question $i'));
    }

    // Card ids follow insertion order on a fresh database; confirm the
    // mapping through the contract rather than assuming it.
    final due = await backend.listDueCards(deck.id);
    final cardIdByNote = {for (final s in due.items) s.note.id: s.card.id};
    final c1 = cardIdByNote[1]!;
    final c2 = cardIdByNote[2]!;
    final c3 = cardIdByNote[3]!;
    final c4 = cardIdByNote[4]!;

    // c1: pass -> review. c2: fail -> learning.
    // c3: pass then fail -> relearning. c4: untouched -> new.
    await backend.reviewCard(c1, ReviewGrade.pass);
    await backend.reviewCard(c2, ReviewGrade.fail);
    await backend.reviewCard(c3, ReviewGrade.pass);
    await backend.reviewCard(c3, ReviewGrade.fail);

    await backend.setCardSuspended(c4, true);
    await backend.setCardFlag(c1, CardFlag.red);
    await backend.setCardFlag(c2, CardFlag.green);

    // Backdate c1's due date so exactly one reviewed, active card is
    // due right now (new cards are disjoint from the due count).
    await (database.update(database.cards)..where((t) => t.id.equals(c1)))
        .write(
      db.CardsCompanion(
        due: drift.Value(
          DateTime.now().toUtc().subtract(const Duration(hours: 1)),
        ),
      ),
    );

    final stats = await backend.getDeckStats(deck.id);
    final now = DateTime.now().toUtc();

    expect(stats.totalNotes, 4);
    expect(stats.totalCards, 4);
    expect(stats.newCount, 1);
    expect(stats.learningCount, 1);
    expect(stats.reviewCount, 1);
    expect(stats.relearningCount, 1);
    expect(stats.dueTodayCount, 1);

    // c2/c3 are due ~tomorrow; c1 is past due; c4 is suspended.
    expect(stats.nextDueAt, isNotNull);
    expect(stats.nextDueAt!.isAfter(now), true);
    expect(
      stats.nextDueAt!.difference(now).inDays,
      lessThanOrEqualTo(2),
    );

    expect(stats.avgStability, isNotNull);
    expect(stats.avgStability!, greaterThan(0));
    expect(stats.avgDifficulty, inInclusiveRange(1, 10));
    expect(stats.avgRetrievability, inInclusiveRange(0, 1));

    expect(stats.reviewsLast7Days, 4);
    expect(stats.reviewsLast30Days, 4);
    expect(stats.retentionRate, 0.5); // 2 passes of 4 reviews

    expect(stats.suspendedCount, 1);
    expect(stats.leechCount, 0);
    expect(stats.flagCounts[CardFlag.red], 1);
    expect(stats.flagCounts[CardFlag.green], 1);
    expect(stats.flagCounts[CardFlag.none], 2);
    expect(stats.flagCounts[CardFlag.yellow], 0);
  });

  test('stats are scoped to the deck', () async {
    final a = await backend.createDeck('A');
    final b = await backend.createDeck('B');
    await backend.createNote(a.id, input('QA'));
    await backend.createNote(b.id, input('QB'));
    await backend.createNote(b.id, input('QB2'));

    final dueB = await backend.listDueCards(b.id);
    await backend.reviewCard(dueB.items.first.card.id, ReviewGrade.pass);

    final statsA = await backend.getDeckStats(a.id);
    final statsB = await backend.getDeckStats(b.id);
    expect(statsA.totalCards, 1);
    expect(statsA.reviewsLast30Days, 0);
    expect(statsA.newCount, 1);
    expect(statsB.totalCards, 2);
    expect(statsB.reviewsLast30Days, 1);
    expect(statsB.reviewCount, 1);
    expect(statsB.newCount, 1);
  });
}
