import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:test/test.dart';

void main() {
  Note makeNote({
    int id = 1,
    int deckId = 1,
    String question = 'How do you say hello?',
    String tags = 'spanish,basics',
    String explanation = 'Hola is the common greeting.',
  }) =>
      Note(
        id: id,
        deckId: deckId,
        question: question,
        option1: 'Hola',
        option2: 'Adios',
        option3: 'Gracias',
        option4: 'Por favor',
        answer: 1,
        explanation: explanation,
        tags: tags,
        createdAt: DateTime.utc(2026),
      );

  group('noteMatchesQuery', () {
    test('blank query matches everything', () {
      final note = makeNote();
      expect(noteMatchesQuery(note, 'Spanish', ''), isTrue);
      expect(noteMatchesQuery(note, 'Spanish', '   '), isTrue);
    });

    test('matches question case-insensitively', () {
      final note = makeNote();
      expect(noteMatchesQuery(note, 'Spanish', 'HELLO'), isTrue);
      expect(noteMatchesQuery(note, 'Spanish', 'goodbye'), isFalse);
    });

    test('matches options, explanation and tags', () {
      final note = makeNote();
      expect(noteMatchesQuery(note, 'Spanish', 'adios'), isTrue);
      expect(noteMatchesQuery(note, 'Spanish', 'common greeting'), isTrue);
      expect(noteMatchesQuery(note, 'Spanish', 'basics'), isTrue);
    });

    test('matches the deck name', () {
      // Tags deliberately avoid the deck name so only the deck name
      // can satisfy the query.
      final note = makeNote(tags: 'verbs');
      expect(noteMatchesQuery(note, 'Spanish', 'spanish'), isTrue);
      expect(noteMatchesQuery(note, 'French', 'spanish'), isFalse);
    });

    test('every token must match, in any order', () {
      final note = makeNote();
      expect(noteMatchesQuery(note, 'Spanish', 'hello hola'), isTrue);
      expect(noteMatchesQuery(note, 'Spanish', 'hola hello'), isTrue);
      expect(noteMatchesQuery(note, 'Spanish', 'hello goodbye'), isFalse);
    });
  });

  group('searchNotes (backend)', () {
    late GlyphBackend backend;

    setUp(() {
      backend = openGlyphBackendInMemory();
    });

    tearDown(() => backend.close());

    Future<void> seed() async {
      final spanish = await backend.createDeck('Spanish');
      final french = await backend.createDeck('French');
      await backend.createNote(
        spanish.id,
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
      await backend.createNote(
        french.id,
        const NoteInput(
          question: 'How do you say goodbye?',
          option1: 'Au revoir',
          option2: 'Bonjour',
          option3: 'Merci',
          option4: 'Salut',
          answer: 1,
          explanation: '',
          tags: 'french,basics',
        ),
      );
    }

    test('blank query returns every note with its deck name', () async {
      await seed();
      final result = await backend.searchNotes('');
      expect(result.totalItems, 2);
      expect(result.items.map((b) => b.deckName), ['Spanish', 'French']);
    });

    test('query filters across decks by content and deck name', () async {
      await seed();

      final byContent = await backend.searchNotes('goodbye');
      expect(byContent.totalItems, 1);
      expect(byContent.items.single.deckName, 'French');

      final byDeck = await backend.searchNotes('spanish');
      expect(byDeck.totalItems, 1);
      expect(byDeck.items.single.note.question, 'How do you say hello?');

      final byTag = await backend.searchNotes('basics');
      expect(byTag.totalItems, 2);

      final none = await backend.searchNotes('klingon');
      expect(none.totalItems, 0);
      expect(none.items, isEmpty);
    });
  });
}
