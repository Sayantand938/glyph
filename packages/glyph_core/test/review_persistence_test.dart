import 'dart:io';

import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:sqlite3/sqlite3.dart';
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


  group('review after elapsed time (file-backed)', () {
    test('a due reviewed card evolves by FSRS nextState', () async {
      final dir = await Directory.systemTemp.createTemp('glyph_review');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/review.sqlite';
      final backend = openGlyphBackend(path);
      addTearDown(backend.close);

      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, validInput());
      final cardId = (await backend.listDueCards(deck.id)).items.single.card.id;
      await backend.reviewCard(cardId, ReviewGrade.pass);

      // Wind the clock back 10 days since the last review and make the
      // card due again, straight through SQL (SQLite allows a second
      // connection while Drift holds the file open).
      final tenDaysAgo =
          (DateTime.now().toUtc().millisecondsSinceEpoch -
                  10 * Duration.millisecondsPerDay) ~/
              1000;
      final raw = sqlite3.open(path);
      raw.execute(
        'UPDATE cards SET due = 0, last_review = $tenDaysAgo WHERE id = $cardId',
      );
      raw.dispose();

      final due = await backend.listDueCards(deck.id);
      expect(due.totalItems, 1);

      // The wound-back card counts as due in the deck summary.
      final summary = (await backend.listDecks()).items.single;
      expect(summary.totalCount, 1);
      expect(summary.newCount, 0);
      expect(summary.dueCount, 1);

      final result = await backend.reviewCard(cardId, ReviewGrade.pass);
      expect(result.card.reps, 2);

      // Expected state: FSRS-7 nextState after 10 elapsed days, Good.
      final fsrs = Fsrs();
      final expected =
          fsrs.nextState(fsrs.initialState(3), 10.0, 3);
      expectClose(result.card.stability, expected.stability,
          reason: 'stability after 10 days');
      expectClose(result.card.difficulty, expected.difficulty,
          reason: 'difficulty after 10 days');
      expectClose(result.card.stabilityFast, expected.stabilityFast,
          reason: 'stabilityFast after 10 days');
      final rawInterval = fsrs.nextInterval(expected, 0.9);
      // The backend fuzzes: whole days within the raw interval's bounds.
      final (lower, upper) =
          constrainedFuzzBounds(rawInterval, 1, maxFuzzIntervalDays);
      expect(result.scheduledDays, inInclusiveRange(lower, upper),
          reason: 'fuzzed interval within bounds of raw $rawInterval');
      expect(result.scheduledDays, result.scheduledDays.roundToDouble(),
          reason: 'fuzzed intervals are whole days');
    });
  });

  group('migration v4 -> v6', () {
    test('legacy cards gain FSRS columns and are due immediately', () async {
      final dir = await Directory.systemTemp.createTemp('glyph_migration');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/v4.sqlite';

      // The real v4 shape: decks/notes/cards without FSRS columns.
      final raw = sqlite3.open(path);
      raw.execute('PRAGMA user_version = 4');
      raw.execute('''
        CREATE TABLE decks (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          created_at INTEGER NOT NULL
        )
      ''');
      raw.execute('''
        CREATE TABLE notes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          deck_id INTEGER NOT NULL REFERENCES decks(id),
          question TEXT NOT NULL,
          option_1 TEXT NOT NULL,
          option_2 TEXT NOT NULL,
          option_3 TEXT NOT NULL,
          option_4 TEXT NOT NULL,
          answer INTEGER NOT NULL,
          explanation TEXT NOT NULL,
          tags TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )
      ''');
      raw.execute('''
        CREATE TABLE cards (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          note_id INTEGER NOT NULL REFERENCES notes(id),
          deck_id INTEGER NOT NULL REFERENCES decks(id),
          created_at INTEGER NOT NULL
        )
      ''');
      raw.execute(
        "INSERT INTO decks (name, created_at) VALUES ('DECK1', 1766431793)",
      );
      raw.execute('''
        INSERT INTO notes (deck_id, question, option_1, option_2, option_3,
          option_4, answer, explanation, tags, created_at)
        VALUES (1, 'Q?', 'a', 'b', 'c', 'd', 1, '', 'spanish,basics', 1766431793)
      ''');
      raw.execute(
        'INSERT INTO cards (note_id, deck_id, created_at) VALUES (1, 1, 1766431793)',
      );
      raw.dispose();

      final backend = openGlyphBackend(path);
      addTearDown(backend.close);

      final decks = await backend.listDecks();
      expect(decks.items.single.deck.name, 'DECK1');

      // The legacy card is due immediately and counts as new.
      final due = await backend.listDueCards(decks.items.single.deck.id);
      expect(due.totalItems, 1);
      final study = due.items.single;
      expect(study.card.isNew, isTrue);
      expect(study.card.stability, 0);
      expect(study.note.question, 'Q?');

      // v6 migrated the denormalized tags column into tags + note_tags
      // rows; reads reconstruct the comma-separated string.
      expect(study.note.tags, 'spanish,basics');
      final tagList = await backend.listTags();
      expect(tagList.items.map((t) => t.name), ['basics', 'spanish']);
      expect(tagList.items.map((t) => t.noteCount), [1, 1]);

      // And it can be graded.
      final result =
          await backend.reviewCard(study.card.id, ReviewGrade.pass);
      expect(result.card.reps, 1);
      expectClose(result.card.stability, 3.9221);

      // Verify the migrated schema through a second connection.
      final check = sqlite3.open(path);
      final version = check.select('PRAGMA user_version');
      expect(version.first.values.first, 6);
      final columns = check
          .select('PRAGMA table_info(cards)')
          .map((r) => r.values[1] as String)
          .toList();
      for (final name in [
        'stability',
        'difficulty',
        'stability_fast',
        'due',
        'reps',
        'lapses',
        'last_review',
      ]) {
        expect(columns, contains(name), reason: 'missing column $name');
      }
      check.dispose();
    });
  });

  group('leech suspension', () {
    test('a card at the leech limit leaves the due list and due count',
        () async {
      final dir = await Directory.systemTemp.createTemp('glyph_leech');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/leech.sqlite';
      final backend = openGlyphBackend(path);
      addTearDown(backend.close);

      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, validInput());
      final cardId =
          (await backend.listDueCards(deck.id)).items.single.card.id;

      final raw = sqlite3.open(path);
      addTearDown(raw.dispose);

      // Fail the card up to one below the limit — still due when its
      // day comes (due forced to the past between reviews).
      for (var i = 0; i < CardRules.leechLimit - 1; i++) {
        await backend.reviewCard(cardId, ReviewGrade.fail);
        raw.execute('UPDATE cards SET due = 0 WHERE id = $cardId');
      }
      expect((await backend.listDueCards(deck.id)).totalItems, 1);

      // The failing review that reaches the limit suspends the card.
      await backend.reviewCard(cardId, ReviewGrade.fail);
      raw.execute('UPDATE cards SET due = 0 WHERE id = $cardId');
      expect((await backend.listDueCards(deck.id)).totalItems, 0);

      // Deck summary: total still counts the card, due does not.
      final summary = (await backend.listDecks()).items.single;
      expect(summary.totalCount, 1);
      expect(summary.newCount, 0);
      expect(summary.dueCount, 0);
    });
  });
}
