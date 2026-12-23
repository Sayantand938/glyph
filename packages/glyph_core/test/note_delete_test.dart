import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:test/test.dart';

void main() {
  group('deleteNote', () {
    late GlyphBackend backend;

    setUp(() {
      backend = openGlyphBackendInMemory();
    });

    tearDown(() => backend.close());

    const input = NoteInput(
      question: 'How do you say hello?',
      option1: 'Hola',
      option2: 'Adios',
      option3: 'Gracias',
      option4: 'Por favor',
      answer: 1,
      explanation: 'Hola is the common greeting.',
      tags: 'spanish,basics',
    );

    test('removes the note, its card, tag links and review history', (
      ) async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, input);
      // Give the card a review history and user state to cascade away.
      await backend.reviewCard(note.id, ReviewGrade.pass);
      await backend.setCardFlag(note.id, CardFlag.red);
      await backend.setCardSuspended(note.id, true);

      await backend.deleteNote(note.id);

      // The note and its card are gone from every read path.
      expect((await backend.listNotes(deck.id)).items, isEmpty);
      expect((await backend.searchNotes('')).items, isEmpty);
      expect((await backend.listDueCards(deck.id)).items, isEmpty);
      expect(await backend.getReviewCount(), 0);

      // Stats no longer count the deleted card.
      final stats = await backend.getDeckStats(deck.id);
      expect(stats.totalNotes, 0);
      expect(stats.totalCards, 0);
      expect(stats.flagCounts[CardFlag.red], 0);
      expect(stats.suspendedCount, 0);
    });

    test('tags themselves survive; only the note links go', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, input);
      // A second note keeps the shared tags alive.
      await backend.createNote(deck.id, input);

      await backend.deleteNote(note.id);

      final tags = await backend.listTags();
      expect(tags.items.map((t) => t.name), containsAll(['spanish', 'basics']));
      // The surviving note still carries both tags.
      expect(tags.items.every((t) => t.noteCount == 1), true);
    });

    test('unknown note: 404', () async {
      expect(
        () => backend.deleteNote(999),
        throwsA(
          isA<ApiFailure>()
              .having((f) => f.statusCode, 'status', 404)
              .having((f) => f.field, 'field', 'noteId'),
        ),
      );
    });

    test('other notes in the deck are untouched', () async {
      final deck = await backend.createDeck('Spanish');
      final first = await backend.createNote(deck.id, input);
      const other = NoteInput(
        question: 'How do you say goodbye?',
        option1: 'Adios',
        option2: 'Hola',
        option3: 'Gracias',
        option4: 'Por favor',
        answer: 1,
        explanation: '',
        tags: 'spanish',
      );
      final second = await backend.createNote(deck.id, other);

      await backend.deleteNote(first.id);

      final list = await backend.listNotes(deck.id);
      expect(list.items.map((n) => n.id), [second.id]);
    });
  });
}
