import 'dart:io';

import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  group('limits', () {
    test('exposes domain limits as runtime data', () {
      final backend = openGlyphBackendInMemory();
      addTearDown(backend.close);

      final limits = backend.limits;
      expect(limits.deckNameMaxLength, DeckRules.nameMaxLength);
      expect(limits.noteFieldMaxLength, NoteRules.textFieldMaxLength);
      expect(limits.noteTagsMaxLength, NoteRules.tagsMaxLength);
      expect(limits.answerOptionCount, NoteRules.answerOptionCount);
    });
  });

  group('createNote', () {
    late GlyphBackend backend;

    setUp(() {
      backend = openGlyphBackendInMemory();
    });

    tearDown(() => backend.close());

    NoteInput validInput({
      String question = 'How do you say hello?',
      int answer = 1,
    }) =>
        NoteInput(
          question: question,
          option1: 'Hola',
          option2: 'Adios',
          option3: 'Gracias',
          option4: 'Por favor',
          answer: answer,
          explanation: 'Hola is the common greeting.',
          tags: 'spanish,basics',
        );

    test('creates a note and its card — 1:1 — in one transaction',
        () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, validInput());

      expect(note.id, greaterThan(0));
      expect(note.deckId, deck.id);
      expect(note.question, 'How do you say hello?');
      expect(note.option1, 'Hola');
      expect(note.option4, 'Por favor');
      expect(note.answer, 1);
      expect(note.explanation, 'Hola is the common greeting.');
      expect(note.tags, 'spanish,basics');

      final detail = await backend.getDeck(deck.id);
      expect(detail.noteCount, 1);
      expect(detail.cardCount, 1);
    });

    test('counts grow over multiple notes', () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, validInput());
      await backend.createNote(
          deck.id, validInput(question: 'How do you say goodbye?'));

      final detail = await backend.getDeck(deck.id);
      expect(detail.noteCount, 2);
      expect(detail.cardCount, 2);
    });

    test('listNotes returns notes oldest first', () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, validInput(question: 'First'));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await backend.createNote(deck.id, validInput(question: 'Second'));

      final list = await backend.listNotes(deck.id);
      expect(list.totalItems, 2);
      expect(list.items[0].question, 'First');
      expect(list.items[1].question, 'Second');
    });

    test('trims surrounding whitespace from all fields', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(
        deck.id,
        const NoteInput(
          question: '  Padded?  ',
          option1: ' a ',
          option2: ' b ',
          option3: ' c ',
          option4: ' d ',
          answer: 2,
          explanation: '  why  ',
          tags: ' x,y ',
        ),
      );
      expect(note.question, 'Padded?');
      expect(note.option1, 'a');
      expect(note.explanation, 'why');
      expect(note.tags, 'x,y');
      expect(note.answer, 2);
    });

    test('rejects a blank question with field question', () async {
      final deck = await backend.createDeck('Spanish');
      await expectLater(
        backend.createNote(
          deck.id,
          const NoteInput(
            question: '   ',
            option1: 'a',
            option2: 'b',
            option3: 'c',
            option4: 'd',
            answer: 1,
            explanation: '',
            tags: '',
          ),
        ),
        throwsA(
          isA<ApiFailure>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.field, 'field', 'question'),
        ),
      );
      final detail = await backend.getDeck(deck.id);
      expect(detail.noteCount, 0);
      expect(detail.cardCount, 0);
    });

    test('rejects a blank option_3 with field option_3', () async {
      final deck = await backend.createDeck('Spanish');
      await expectLater(
        backend.createNote(
          deck.id,
          const NoteInput(
            question: 'Q?',
            option1: 'a',
            option2: 'b',
            option3: '   ',
            option4: 'd',
            answer: 1,
            explanation: '',
            tags: '',
          ),
        ),
        throwsA(
          isA<ApiFailure>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.field, 'field', 'option_3'),
        ),
      );
    });

    test('rejects answer 0, 5 and -1 with field answer', () async {
      final deck = await backend.createDeck('Spanish');
      for (final bad in [0, 5, -1]) {
        await expectLater(
          backend.createNote(deck.id, validInput(answer: bad)),
          throwsA(
            isA<ApiFailure>()
                .having((e) => e.statusCode, 'statusCode', 400)
                .having((e) => e.field, 'field', 'answer'),
          ),
        );
      }
      final detail = await backend.getDeck(deck.id);
      expect(detail.noteCount, 0);
    });

    test('rejects an over-long question', () async {
      final deck = await backend.createDeck('Spanish');
      final long = 'x' * (NoteRules.textFieldMaxLength + 1);
      await expectLater(
        backend.createNote(deck.id, validInput(question: long)),
        throwsA(
          isA<ApiFailure>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.field, 'field', 'question'),
        ),
      );
    });

    test('accepts empty explanation and tags (optional fields)', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(
        deck.id,
        const NoteInput(
          question: 'Q?',
          option1: 'a',
          option2: 'b',
          option3: 'c',
          option4: 'd',
          answer: 4,
          explanation: '',
          tags: '',
        ),
      );
      expect(note.explanation, isEmpty);
      expect(note.tags, isEmpty);
      expect(note.answer, 4);
    });

    test('unknown deck -> 404 and nothing is created', () async {
      await expectLater(
        backend.createNote(999, validInput()),
        throwsA(
          isA<ApiFailure>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });

    test('getDeck on unknown id -> 404', () async {
      await expectLater(
        backend.getDeck(999),
        throwsA(
          isA<ApiFailure>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });
  });

  group('migration', () {
    test('v1 file (legacy TEXT decks) upgrades to v6: decks converted, notes work',
        () async {
      final dir = await Directory.systemTemp.createTemp('glyph_migration');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/v1.sqlite';

      // Build the REAL v1 shape by hand: decks only, user_version 1,
      // created_at TEXT holding an ISO-8601 string, no UNIQUE on name.
      final raw = sqlite3.open(path);
      raw.execute('PRAGMA user_version = 1');
      raw.execute('''
        CREATE TABLE decks (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          created_at TEXT NOT NULL
        )
      ''');
      raw.execute(
        "INSERT INTO decks (name, created_at) VALUES ('DECK1', '2026-12-22T15:49:53.086804Z')",
      );
      // Digit-string timestamps (integers written into a TEXT-affinity
      // column) must survive the migration too.
      raw.execute(
        "INSERT INTO decks (name, created_at) VALUES ('DECK2', '1735689600')",
      );
      raw.dispose();

      final backend = openGlyphBackend(path);
      addTearDown(backend.close);

      final decks = await backend.listDecks();
      expect(decks.totalItems, 2);
      // listDecks orders by createdAt, so look decks up by name.
      final deck1 =
          decks.items.firstWhere((d) => d.deck.name == 'DECK1').deck;
      final deck2 =
          decks.items.firstWhere((d) => d.deck.name == 'DECK2').deck;
      // ISO text and digit strings both convert to unix seconds
      // (sub-second precision is lost — dates are stored as seconds).
      // Drift reads INTEGER timestamps back as local DateTimes (same
      // instant), so compare in UTC.
      expect(deck1.createdAt.toUtc(), DateTime.utc(2026, 12, 22, 15, 49, 53));
      expect(deck2.createdAt.toUtc(), DateTime.utc(2025, 1, 1));

      // New strict-schema notes work on the migrated file.
      final note = await backend.createNote(
        deck1.id,
        const NoteInput(
          question: 'How do you say hello?',
          option1: 'Hola',
          option2: 'Adios',
          option3: 'Gracias',
          option4: 'Por favor',
          answer: 1,
          explanation: 'Hola is the common greeting.',
          tags: 'spanish,basics',
        ),
      );
      expect(note.question, 'How do you say hello?');

      final detail = await backend.getDeck(deck1.id);
      expect(detail.noteCount, 1);
      expect(detail.cardCount, 1);

      // Verify the rebuilt table through a second connection (SQLite
      // allows concurrent readers while Drift holds the file open).
      final check = sqlite3.open(path);
      final version = check.select('PRAGMA user_version');
      expect(version.first.values.first, 6);

      final ddl = check.select(
        "SELECT sql FROM sqlite_master WHERE name = 'decks'",
      ).first.values.first as String;
      expect(ddl, contains('UNIQUE'));
      expect(ddl, contains('created_at" INTEGER'));

      final types = check.select('SELECT typeof(created_at) FROM decks');
      expect(types.map((r) => r.values.first), everyElement('integer'));
      check.dispose();
    });
  });
}
