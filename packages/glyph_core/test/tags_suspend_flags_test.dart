import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:test/test.dart';

void main() {
  late GlyphBackend backend;

  setUp(() {
    backend = openGlyphBackendInMemory();
  });

  tearDown(() => backend.close());

  const input = NoteInput(
    question: 'Q?',
    option1: 'a',
    option2: 'b',
    option3: 'c',
    option4: 'd',
    answer: 1,
    explanation: '',
    tags: 'spanish,basics',
  );

  group('normalized tags', () {
    test('createNote normalizes tags into rows and reads reconstruct', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, input);

      // Returned note carries the normalized (deduped, trimmed) string.
      expect(note.tags, 'spanish,basics');

      // listNotes reconstructs from the join tables.
      final list = await backend.listNotes(deck.id);
      expect(list.items.single.tags, 'spanish,basics');

      // listTags serves the normalized rows with counts.
      final tagList = await backend.listTags();
      expect(tagList.items.map((t) => t.name), ['basics', 'spanish']);
      expect(tagList.items.map((t) => t.noteCount), [1, 1]);
    });

    test('duplicate and messy tag input is normalized', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(
        deck.id,
        const NoteInput(
          question: 'Q?',
          option1: 'a',
          option2: 'b',
          option3: 'c',
          option4: 'd',
          answer: 1,
          explanation: '',
          tags: '  Spanish ,spanish, BASICS,,basics ',
        ),
      );
      // Case-insensitive dedupe, first spelling wins, trimmed.
      expect(note.tags, 'Spanish,BASICS');
      final tagList = await backend.listTags();
      expect(tagList.totalItems, 2);
    });

    test('updateNote rewrites tag joins', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, input);

      await backend.updateNote(
        note.id,
        const NoteInput(
          question: 'Q?',
          option1: 'a',
          option2: 'b',
          option3: 'c',
          option4: 'd',
          answer: 1,
          explanation: '',
          tags: 'french',
        ),
      );

      final list = await backend.listNotes(deck.id);
      expect(list.items.single.tags, 'french');
      final tagList = await backend.listTags();
      // Old tags remain as rows until deleted as unused.
      expect(tagList.items.map((t) => t.name), ['basics', 'french', 'spanish']);
      expect(
        tagList.items.firstWhere((t) => t.name == 'spanish').noteCount,
        0,
      );
    });

    test('over-long tag name is refused with field tags', () async {
      final deck = await backend.createDeck('Spanish');
      await expectLater(
        backend.createNote(
          deck.id,
          NoteInput(
            question: 'Q?',
            option1: 'a',
            option2: 'b',
            option3: 'c',
            option4: 'd',
            answer: 1,
            explanation: '',
            tags: 'x' * 51,
          ),
        ),
        throwsA(
          isA<ApiFailure>()
              .having((f) => f.statusCode, 'statusCode', 400)
              .having((f) => f.field, 'field', 'tags'),
        ),
      );
    });

    test('renameTag renames and refuses conflicts', () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, input);
      final tagList = await backend.listTags();
      final spanish = tagList.items.firstWhere((t) => t.name == 'spanish');

      final renamed = await backend.renameTag(spanish.id, 'español');
      expect(renamed.name, 'español');

      final notes = await backend.listNotes(deck.id);
      expect(notes.items.single.tags, contains('español'));

      final basics = (await backend.listTags()).items
          .firstWhere((t) => t.name == 'basics');
      await expectLater(
        backend.renameTag(spanish.id, 'basics'),
        throwsA(
          isA<ApiFailure>().having((f) => f.statusCode, 'statusCode', 409),
        ),
      );
      await expectLater(
        backend.renameTag(999, 'nope'),
        throwsA(
          isA<ApiFailure>().having((f) => f.statusCode, 'statusCode', 404),
        ),
      );
      expect(basics.name, 'basics');
    });

    test('mergeTags moves joins and deletes the source', () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, input);
      await backend.createNote(
        deck.id,
        const NoteInput(
          question: 'Q2?',
          option1: 'a',
          option2: 'b',
          option3: 'c',
          option4: 'd',
          answer: 1,
          explanation: '',
          tags: 'basics',
        ),
      );
      final tagList = await backend.listTags();
      final spanish = tagList.items.firstWhere((t) => t.name == 'spanish');
      final basics = tagList.items.firstWhere((t) => t.name == 'basics');

      await backend.mergeTags(spanish.id, basics.id);

      final after = await backend.listTags();
      expect(after.items.map((t) => t.name), ['basics']);
      expect(after.items.single.noteCount, 2);

      final notes = await backend.listNotes(deck.id);
      expect(notes.items[0].tags, 'basics');
      expect(notes.items[1].tags, 'basics');
    });

    test('deleteUnusedTags removes only unreferenced tags', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, input);
      await backend.updateNote(
        note.id,
        const NoteInput(
          question: 'Q?',
          option1: 'a',
          option2: 'b',
          option3: 'c',
          option4: 'd',
          answer: 1,
          explanation: '',
          tags: 'spanish',
        ),
      );

      final deleted = await backend.deleteUnusedTags();
      expect(deleted, 1); // 'basics' lost its only note
      final tagList = await backend.listTags();
      expect(tagList.items.map((t) => t.name), ['spanish']);
    });

    test('searchNotes filters by exact tag name', () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, input);
      await backend.createNote(
        deck.id,
        const NoteInput(
          question: 'Q2?',
          option1: 'a',
          option2: 'b',
          option3: 'c',
          option4: 'd',
          answer: 1,
          explanation: '',
          tags: 'french',
        ),
      );

      final filtered = await backend.searchNotes('', tag: 'spanish');
      expect(filtered.totalItems, 1);
      expect(filtered.items.single.note.question, 'Q?');

      // Case-insensitive tag match.
      final upper = await backend.searchNotes('', tag: 'SPANISH');
      expect(upper.totalItems, 1);

      // Unknown tag → empty result, not an error.
      final none = await backend.searchNotes('', tag: 'klingon');
      expect(none.totalItems, 0);
    });
  });

  group('suspended cards', () {
    test('suspended cards leave the due list and refuse reviews', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, input);
      final due = await backend.listDueCards(deck.id);
      final cardId = due.items.single.card.id;

      await backend.setCardSuspended(cardId, true);

      final afterSuspend = await backend.listDueCards(deck.id);
      expect(afterSuspend.items, isEmpty);

      await expectLater(
        backend.reviewCard(cardId, ReviewGrade.pass),
        throwsA(
          isA<ApiFailure>().having((f) => f.statusCode, 'statusCode', 409),
        ),
      );

      await backend.setCardSuspended(cardId, false);
      final afterRestore = await backend.listDueCards(deck.id);
      expect(afterRestore.totalItems, 1);
      expect(afterRestore.items.single.note.id, note.id);
    });

    test('suspended cards are excluded from the next-due hint', () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, input);
      final due = await backend.listDueCards(deck.id);
      final cardId = due.items.single.card.id;
      await backend.reviewCard(cardId, ReviewGrade.pass);

      final withCard = await backend.listDueCards(deck.id);
      expect(withCard.nextDueAt, isNotNull);

      await backend.setCardSuspended(cardId, true);
      final withoutCard = await backend.listDueCards(deck.id);
      expect(withoutCard.nextDueAt, isNull);
    });

    test('unknown card throws 404', () async {
      await expectLater(
        backend.setCardSuspended(999, true),
        throwsA(
          isA<ApiFailure>().having((f) => f.statusCode, 'statusCode', 404),
        ),
      );
      await expectLater(
        backend.setCardFlag(999, CardFlag.red),
        throwsA(
          isA<ApiFailure>().having((f) => f.statusCode, 'statusCode', 404),
        ),
      );
    });
  });

  group('flags', () {
    test('setCardFlag persists and browse serves it', () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, input);
      final due = await backend.listDueCards(deck.id);
      final cardId = due.items.single.card.id;

      await backend.setCardFlag(cardId, CardFlag.red);

      final browse = await backend.searchNotes('');
      expect(browse.items.single.flag, CardFlag.red);
      expect(browse.items.single.cardId, cardId);

      // Flag filter.
      final red = await backend.searchNotes('', flag: CardFlag.red);
      expect(red.totalItems, 1);
      final yellow = await backend.searchNotes('', flag: CardFlag.yellow);
      expect(yellow.totalItems, 0);

      // Scheduling preserves the flag.
      final reviewed = await backend.reviewCard(cardId, ReviewGrade.pass);
      expect(reviewed.card.flag, CardFlag.red);
    });

    test('flag storage round-trips through the enum', () {
      expect(CardFlag.fromStorage('green'), CardFlag.green);
      expect(CardFlag.fromStorage('bogus'), CardFlag.none);
      expect(CardFlag.yellow.storageName, 'yellow');
      // Values removed from the enum (older databases may still hold
      // them) read back as none.
      expect(CardFlag.fromStorage('blue'), CardFlag.none);
      expect(CardFlag.fromStorage('violet'), CardFlag.none);
      expect(CardFlag.fromStorage('pink'), CardFlag.none);
    });
  });

  group('review log', () {
    test('every review writes a log row with elapsed time', () async {
      final deck = await backend.createDeck('Spanish');
      await backend.createNote(deck.id, input);
      final due = await backend.listDueCards(deck.id);
      final cardId = due.items.single.card.id;

      await backend.reviewCard(cardId, ReviewGrade.pass);
      await backend.reviewCard(cardId, ReviewGrade.fail);

      // The log is internal — verified indirectly through the optimizer
      // inputs in phase 7; here we assert reviews still work after the
      // schema change and the due list reflects both gradings.
      final after = await backend.listDueCards(deck.id);
      expect(after.items, isEmpty); // both reviews scheduled ahead
      expect(after.nextDueAt, isNotNull);
    });
  });
}
