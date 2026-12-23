import 'dart:math' as math;

import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:test/test.dart';

void main() {
  void expectClose(double actual, double expected,
      {double rel = 1e-3, String? reason}) {
    final tol = rel * expected.abs() + 1e-7;
    expect((actual - expected).abs() <= tol, isTrue,
        reason: reason ?? 'expected $expected ± $tol, got $actual');
  }

  NoteInput validInput({String question = 'How do you say hello?'}) =>
      NoteInput(
        question: question,
        option1: 'Hola',
        option2: 'Adios',
        option3: 'Gracias',
        option4: 'Por favor',
        answer: 1,
        explanation: 'Hola is the common greeting.',
        tags: 'spanish,basics',
      );

  group('limits', () {
    test('exposes scheduling limits as runtime data', () {
      final backend = openGlyphBackendInMemory();
      addTearDown(backend.close);

      expect(backend.limits.desiredRetention, CardRules.desiredRetention);
      expect(backend.limits.minIntervalDays, CardRules.minIntervalDays);
      expect(backend.limits.leechLimit, CardRules.leechLimit);
      expect(backend.limits.desiredRetention, 0.9);
      expect(backend.limits.minIntervalDays, 1);
      expect(backend.limits.leechLimit, 8);
    });
  });

  group('Scheduler (pure domain)', () {
    final scheduler = Scheduler();
    final now = DateTime.utc(2026, 12, 22, 12);

    Card newCard() => Card(
          id: 1,
          noteId: 1,
          deckId: 1,
          createdAt: now,
          stability: 0,
          difficulty: 0,
          stabilityFast: 0,
          due: now,
          reps: 0,
          lapses: 0,
          lastReview: null,
        );

    test('pass on a new card schedules the FSRS Good interval', () {
      final result = scheduler.review(newCard(), ReviewGrade.pass, now);
      expect(result.card.reps, 1);
      expect(result.card.lapses, 0);
      expect(result.card.lastReview, now);
      expectClose(result.card.stability, 3.9221);
      expectClose(result.card.difficulty, 3.5307243);
      expectClose(result.scheduledDays, 4.7777247);
      expectClose(
        result.card.due.difference(now).inMicroseconds /
            Duration.microsecondsPerDay,
        result.scheduledDays,
      );
    });

    test('fail on a new card is floored at one day — no same-day loop', () {
      // Raw FSRS-7 schedules a failed new card ~3.8e-5 days out
      // (seconds). The floor must override that.
      final raw = Fsrs().nextInterval(Fsrs().initialState(1), 0.9);
      expect(raw, lessThan(0.001));

      final result = scheduler.review(newCard(), ReviewGrade.fail, now);
      expect(result.scheduledDays, 1.0);
      expect(result.card.lapses, 1);
      expectClose(result.card.stability, 0.1104);
      expect(
        result.card.due.difference(now).inDays,
        greaterThanOrEqualTo(1),
      );
    });

    test('clock skew (last review in the future) clamps elapsed to 0', () {
      final reviewed = scheduler.review(newCard(), ReviewGrade.pass, now);
      final skew = scheduler.review(
        reviewed.card,
        ReviewGrade.pass,
        now.subtract(const Duration(days: 5)),
      );
      expect(skew.card.reps, 2);
      expect(skew.card.stability, greaterThan(0));
    });
  });

  group('review flow (backend)', () {
    late GlyphBackend backend;

    setUp(() {
      backend = openGlyphBackendInMemory();
    });

    tearDown(() => backend.close());

    test('a new card is due immediately, with its note', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, validInput());

      final due = await backend.listDueCards(deck.id);
      expect(due.totalItems, 1);
      final study = due.items.single;
      expect(study.card.isNew, isTrue);
      expect(study.card.reps, 0);
      expect(study.card.noteId, note.id);
      expect(study.note.question, 'How do you say hello?');
      expect(study.note.answer, 1);
    });

    test('pass reschedules with FSRS and the card leaves the due list',
        () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, validInput());
      final cardId = (await backend.listDueCards(deck.id)).items.single.card.id;

      final result = await backend.reviewCard(cardId, ReviewGrade.pass);
      expect(result.card.reps, 1);
      expect(result.card.lapses, 0);
      expectClose(result.card.stability, 3.9221);
      // The backend fuzzes (Anki-style): whole days within the bounds
      // of the raw 4.78-day interval. The memory state is untouched.
      final (lower, upper) =
          constrainedFuzzBounds(4.7777247, 1, maxFuzzIntervalDays);
      expect(result.scheduledDays, inInclusiveRange(lower, upper));
      expect(result.scheduledDays, result.scheduledDays.roundToDouble());

      // Due ~4.8 days out — not in the due list anymore.
      expect((await backend.listDueCards(deck.id)).totalItems, 0);
    });

    test('fail floors the interval at one day and counts a lapse', () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, validInput());
      final cardId = (await backend.listDueCards(deck.id)).items.single.card.id;

      final result = await backend.reviewCard(cardId, ReviewGrade.fail);
      expect(result.scheduledDays, 1.0);
      expect(result.card.lapses, 1);
      expect(result.card.reps, 1);
      expectClose(result.card.stability, 0.1104);

      // Not due again the same day.
      expect((await backend.listDueCards(deck.id)).totalItems, 0);
    });

    test('grading one card does not re-queue or hide the others', () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, validInput(question: 'First'));
      await backend.createNote(deck.id, validInput(question: 'Second'));
      final due = await backend.listDueCards(deck.id);
      expect(due.totalItems, 2);

      await backend.reviewCard(due.items.first.card.id, ReviewGrade.pass);

      final remaining = await backend.listDueCards(deck.id);
      expect(remaining.totalItems, 1);
      expect(remaining.items.single.note.question, 'Second');
    });

    test('unknown card and unknown deck raise 404', () async {
      final deck = await backend.createDeck('Spanish');
      await expectLater(
        backend.reviewCard(999, ReviewGrade.pass),
        throwsA(isA<ApiFailure>().having((f) => f.statusCode, 'status', 404)),
      );
      await expectLater(
        backend.listDueCards(999),
        throwsA(isA<ApiFailure>().having((f) => f.statusCode, 'status', 404)),
      );
      expect(deck.id, greaterThan(0));
    });
  });

  group('Scheduler with fuzz (seeded RNG)', () {
    final now = DateTime.utc(2026, 12, 22, 12);

    Card newCard() => Card(
          id: 1,
          noteId: 1,
          deckId: 1,
          createdAt: now,
          stability: 0,
          difficulty: 0,
          stabilityFast: 0,
          due: now,
          reps: 0,
          lapses: 0,
          lastReview: null,
        );

    test('same seed produces the same schedule', () {
      final a = Scheduler(random: math.Random(7)).review(newCard(), ReviewGrade.pass, now);
      final b = Scheduler(random: math.Random(7)).review(newCard(), ReviewGrade.pass, now);
      expect(a.scheduledDays, b.scheduledDays);
      expect(a.card.due, b.card.due);
    });

    test('pass interval is fuzzed to whole days within bounds', () {
      final (lower, upper) =
          constrainedFuzzBounds(4.7777247, 1, maxFuzzIntervalDays);
      for (var seed = 0; seed < 30; seed++) {
        final result = Scheduler(random: math.Random(seed))
            .review(newCard(), ReviewGrade.pass, now);
        expect(result.scheduledDays, inInclusiveRange(lower, upper));
        expect(result.scheduledDays, result.scheduledDays.roundToDouble());
        // The memory state itself is never touched by fuzz.
        expectClose(result.card.stability, 3.9221);
      }
    });

    test('fail interval is never fuzzed — always exactly tomorrow', () {
      for (var seed = 0; seed < 30; seed++) {
        final result = Scheduler(random: math.Random(seed))
            .review(newCard(), ReviewGrade.fail, now);
        expect(result.scheduledDays, 1.0);
      }
    });
  });

  group('deck summary counts', () {
    test('total, new, due and learned are served per deck', () async {
      final backend = openGlyphBackendInMemory();
      addTearDown(backend.close);

      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, validInput(question: 'One'));
      await backend.createNote(deck.id, validInput(question: 'Two'));

      var summary = (await backend.listDecks()).items.single;
      expect(summary.totalCount, 2);
      expect(summary.newCount, 2);
      expect(summary.dueCount, 0);
      expect(summary.learnedCount, 0);

      // Grade both: pass schedules ~4.8 days out, fail is floored to
      // tomorrow — neither is due right now, and neither is new.
      final due = await backend.listDueCards(deck.id);
      await backend.reviewCard(due.items[0].card.id, ReviewGrade.pass);
      await backend.reviewCard(due.items[1].card.id, ReviewGrade.fail);

      summary = (await backend.listDecks()).items.single;
      expect(summary.totalCount, 2);
      expect(summary.newCount, 0);
      expect(summary.dueCount, 0);
      // Only the passed card graduated to the review phase; the
      // failed card is still in initial learning.
      expect(summary.learnedCount, 1);
    });
  });

}
