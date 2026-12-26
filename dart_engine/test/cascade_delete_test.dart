import 'package:dart_engine/dart_engine.dart';
import 'package:test/test.dart';

void main() {
  late GlyphDatabase db;

  setUp(() {
    db = GlyphDatabase.memory();
  });

  tearDown(() async {
    await db.close();
  });

  /// Helper: creates an MCQ note with default options.
  Future<int> makeNote(int deckId, String question) => db.createNote(
        deckId,
        question: question,
        option1: 'A',
        option2: 'B',
        option3: 'C',
        option4: 'D',
        answer: 1,
      );

  /// Helper: inserts a review log for a note.
  Future<void> makeLog(int noteId) => db.insertReviewLog(
        noteId: noteId,
        rating: 3,
        reviewedAt: DateTime.now().toUtc(),
        stateBefore: 0,
        stateAfter: 1,
      );

  group('deleteDeck cascades', () {
    test('removes deck, its notes, and review logs for those notes', () async {
      final deckId = await db.createDeck('To Delete');
      final noteIds = <int>[
        await makeNote(deckId, 'Q1'),
        await makeNote(deckId, 'Q2'),
        await makeNote(deckId, 'Q3'),
      ];
      for (final noteId in noteIds) {
        await makeLog(noteId);
        await makeLog(noteId); // 2 logs per note
      }

      // A second deck that must NOT be affected
      final otherDeckId = await db.createDeck('Keep Me');
      final otherNoteId = await makeNote(otherDeckId, 'Other Q');
      await makeLog(otherNoteId);

      final deleted = await db.deleteDeck(deckId);
      expect(deleted, isTrue);

      // Deck is gone
      expect(await db.getDeckById(deckId), isNull);

      // All its notes are gone
      expect(await db.getNotesForDeck(deckId), isEmpty);
      for (final noteId in noteIds) {
        expect(await db.getNoteById(noteId), isNull);
      }

      // All review logs for those notes are gone
      expect(await db.getReviewLogsForDeck(deckId), isEmpty);

      // Other deck and its data are NOT affected
      expect(await db.getDeckById(otherDeckId), isNotNull);
      expect(await db.getNotesForDeck(otherDeckId), hasLength(1));
      expect(await db.getReviewLogsForDeck(otherDeckId), hasLength(1));
      expect(await db.getNoteById(otherNoteId), isNotNull);
    });
  });

  group('deleteNote cascades', () {
    test('removes the note and its review logs only', () async {
      final deckId = await db.createDeck('Deck');
      final noteToDelete = await makeNote(deckId, 'Q1');
      final noteToKeep = await makeNote(deckId, 'Q2');
      await makeLog(noteToDelete);
      await makeLog(noteToDelete); // 2 logs on the note being deleted
      await makeLog(noteToKeep);

      final deleted = await db.deleteNote(noteToDelete);
      expect(deleted, isTrue);

      // The note is gone
      expect(await db.getNoteById(noteToDelete), isNull);

      // The other note remains
      expect(await db.getNoteById(noteToKeep), isNotNull);
      expect(await db.getNotesForDeck(deckId), hasLength(1));

      // Review logs for the deleted note are gone; the other note's log remains
      final remainingLogs = await db.getReviewLogsForDeck(deckId);
      expect(remainingLogs, hasLength(1));
      expect(remainingLogs.single.noteId, noteToKeep);
    });
  });
}
