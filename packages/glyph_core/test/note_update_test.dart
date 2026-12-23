import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:test/test.dart';

void main() {
  group('updateNote', () {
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

    test('replaces every editable field', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, input);

      final updated = await backend.updateNote(
        note.id,
        const NoteInput(
          question: 'How do you say goodbye?',
          option1: 'Adios',
          option2: 'Hola',
          option3: 'Gracias',
          option4: 'Por favor',
          answer: 1,
          explanation: '',
          tags: 'spanish',
        ),
      );

      expect(updated.id, note.id);
      expect(updated.deckId, deck.id);
      expect(updated.question, 'How do you say goodbye?');
      expect(updated.option1, 'Adios');
      expect(updated.explanation, isEmpty);
      expect(updated.tags, 'spanish');
      // Drift persists timestamps as unix seconds — compare at that
      // granularity, not at full DateTime precision.
      expect(
        updated.createdAt.millisecondsSinceEpoch ~/ 1000,
        note.createdAt.millisecondsSinceEpoch ~/ 1000,
      );

      // Persisted — a fresh read sees the update.
      final list = await backend.listNotes(deck.id);
      expect(list.items.single.question, 'How do you say goodbye?');
    });

    test('normalizes input exactly like createNote', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, input);

      final updated = await backend.updateNote(
        note.id,
        const NoteInput(
          question: '  Trimmed question  ',
          option1: 'Hola',
          option2: 'Adios',
          option3: 'Gracias',
          option4: 'Por favor',
          answer: 2,
          explanation: '',
          tags: '',
        ),
      );
      expect(updated.question, 'Trimmed question');
      expect(updated.answer, 2);
    });

    test('rejects invalid input with field names', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, input);

      await expectLater(
        backend.updateNote(
          note.id,
          const NoteInput(
            question: '',
            option1: 'Hola',
            option2: 'Adios',
            option3: 'Gracias',
            option4: 'Por favor',
            answer: 1,
            explanation: '',
            tags: '',
          ),
        ),
        throwsA(
          isA<ApiFailure>()
              .having((f) => f.statusCode, 'statusCode', 400)
              .having((f) => f.field, 'field', 'question'),
        ),
      );

      await expectLater(
        backend.updateNote(
          note.id,
          const NoteInput(
            question: 'Q',
            option1: 'Hola',
            option2: 'Adios',
            option3: 'Gracias',
            option4: 'Por favor',
            answer: 9,
            explanation: '',
            tags: '',
          ),
        ),
        throwsA(
          isA<ApiFailure>()
              .having((f) => f.statusCode, 'statusCode', 400)
              .having((f) => f.field, 'field', 'answer'),
        ),
      );
    });

    test('throws 404 for an unknown note', () async {
      await expectLater(
        backend.updateNote(999, input),
        throwsA(
          isA<ApiFailure>()
              .having((f) => f.statusCode, 'statusCode', 404)
              .having((f) => f.field, 'field', 'noteId'),
        ),
      );
    });

    test('keeps the card FSRS schedule untouched', () async {
      final deck = await backend.createDeck('Spanish');
      final note = await backend.createNote(deck.id, input);

      // Grade the card, then edit the note.
      final dueBefore = await backend.listDueCards(deck.id);
      final cardId = dueBefore.items.single.card.id;
      final reviewed = await backend.reviewCard(cardId, ReviewGrade.pass);

      await backend.updateNote(
        note.id,
        const NoteInput(
          question: 'Edited question',
          option1: 'Hola',
          option2: 'Adios',
          option3: 'Gracias',
          option4: 'Por favor',
          answer: 1,
          explanation: '',
          tags: '',
        ),
      );

      // The graded card is no longer due — the edit did not reset it.
      final dueAfter = await backend.listDueCards(deck.id);
      expect(dueAfter.items, isEmpty);
      expect(reviewed.card.reps, 1);

      // The all-caught-up state can tell the user when the next card
      // comes due.
      expect(dueAfter.nextDueAt, isNotNull);
      expect(
        dueAfter.nextDueAt!.isAfter(DateTime.now().toUtc()),
        isTrue,
      );
    });
  });
}
