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

  // ---- Deck tests ----

  test('createDeck inserts a deck and returns its id', () async {
    final id = await db.createDeck('Spanish Vocabulary');
    expect(id, greaterThan(0));

    final deck = await db.getDeckById(id);
    expect(deck, isNotNull);
    expect(deck!.name, 'Spanish Vocabulary');
  });

  test('getAllDecks returns all inserted decks', () async {
    await db.createDeck('Deck A');
    await db.createDeck('Deck B');

    final decks = await db.getAllDecks();
    expect(decks.length, 2);
  });

  test('updateDeck renames a deck', () async {
    final id = await db.createDeck('Old Name');
    final updated = await db.updateDeck(id, 'New Name');
    expect(updated, isTrue);

    final deck = await db.getDeckById(id);
    expect(deck!.name, 'New Name');
  });

  test('deleteDeck removes a deck and cascades to notes', () async {
    final deckId = await db.createDeck('To Delete');
    await db.createNote(
      deckId,
      question: 'Q?',
      option1: 'A',
      option2: 'B',
      option3: 'C',
      option4: 'D',
      answer: 1,
    );

    final deleted = await db.deleteDeck(deckId);
    expect(deleted, isTrue);

    final notes = await db.getNotesForDeck(deckId);
    expect(notes, isEmpty);
  });

  test('searchDecks finds decks by partial name', () async {
    await db.createDeck('Spanish Verb');
    await db.createDeck('French Nouns');
    await db.createDeck('Spanish Adjectives');

    final results = await db.searchDecks('Spanish');
    expect(results.length, 2);
  });

  // ---- Note (MCQ) tests ----

  test('createNote inserts an MCQ note with all fields', () async {
    final deckId = await db.createDeck('My Deck');
    final noteId = await db.createNote(
      deckId,
      question: 'What is 2+2?',
      option1: '3',
      option2: '4',
      option3: '5',
      option4: '6',
      answer: 2,
      explanation: 'Basic arithmetic',
      tags: 'math,basic',
    );

    expect(noteId, greaterThan(0));

    final note = await db.getNoteById(noteId);
    expect(note, isNotNull);
    expect(note!.deckId, deckId);
    expect(note.question, 'What is 2+2?');
    expect(note.option1, '3');
    expect(note.option2, '4');
    expect(note.option3, '5');
    expect(note.option4, '6');
    expect(note.answer, 2);
    expect(note.explanation, 'Basic arithmetic');
    expect(note.tags, 'math,basic');
  });

  test('createNote works without optional fields', () async {
    final deckId = await db.createDeck('Deck');
    final noteId = await db.createNote(
      deckId,
      question: 'Capital of France?',
      option1: 'London',
      option2: 'Paris',
      option3: 'Berlin',
      option4: 'Madrid',
      answer: 2,
    );

    final note = await db.getNoteById(noteId);
    expect(note!.explanation, isNull);
    expect(note.tags, isNull);
  });

  test('getNotesForDeck returns only notes for that deck', () async {
    final deckA = await db.createDeck('Deck A');
    final deckB = await db.createDeck('Deck B');

    await db.createNote(deckA, question: 'Q1', option1: 'A', option2: 'B', option3: 'C', option4: 'D', answer: 1);
    await db.createNote(deckA, question: 'Q2', option1: 'A', option2: 'B', option3: 'C', option4: 'D', answer: 2);
    await db.createNote(deckB, question: 'Q3', option1: 'A', option2: 'B', option3: 'C', option4: 'D', answer: 3);

    final notesA = await db.getNotesForDeck(deckA);
    expect(notesA.length, 2);

    final notesB = await db.getNotesForDeck(deckB);
    expect(notesB.length, 1);
  });

  test('updateNote modifies fields', () async {
    final deckId = await db.createDeck('Deck');
    final noteId = await db.createNote(
      deckId,
      question: 'Old Q',
      option1: 'A',
      option2: 'B',
      option3: 'C',
      option4: 'D',
      answer: 1,
    );

    final updated = await db.updateNote(
      noteId,
      question: 'New Q',
      answer: 3,
      explanation: 'New explanation',
    );
    expect(updated, isTrue);

    final note = await db.getNoteById(noteId);
    expect(note!.question, 'New Q');
    expect(note.answer, 3);
    expect(note.explanation, 'New explanation');
    // Unchanged fields remain
    expect(note.option1, 'A');
  });

  test('deleteNote removes a note', () async {
    final deckId = await db.createDeck('Deck');
    final noteId = await db.createNote(
      deckId,
      question: 'Q',
      option1: 'A',
      option2: 'B',
      option3: 'C',
      option4: 'D',
      answer: 1,
    );

    final deleted = await db.deleteNote(noteId);
    expect(deleted, isTrue);

    final note = await db.getNoteById(noteId);
    expect(note, isNull);
  });

  test('countNotesInDeck returns correct count', () async {
    final deckId = await db.createDeck('Deck');
    for (var i = 0; i < 3; i++) {
      await db.createNote(deckId, question: 'Q$i', option1: 'A', option2: 'B', option3: 'C', option4: 'D', answer: 1);
    }

    final count = await db.countNotesInDeck(deckId);
    expect(count, 3);
  });

  // ---- Study filter tests ----

  /// Creates a deck with one new note and one reviewed note.
  /// Returns (deckId, newNoteId, reviewedNoteId).
  Future<(int, int, int)> deckWithNewAndReviewed() async {
    final deckId = await db.createDeck('Study Deck');
    final newNoteId = await db.createNote(
      deckId,
      question: 'New Q',
      option1: 'A',
      option2: 'B',
      option3: 'C',
      option4: 'D',
      answer: 1,
    );
    final reviewedNoteId = await db.createNote(
      deckId,
      question: 'Reviewed Q',
      option1: 'A',
      option2: 'B',
      option3: 'C',
      option4: 'D',
      answer: 1,
    );
    // Review the second note (correct → Good) so it is no longer new.
    await db.reviewCard(noteId: reviewedNoteId, selectedOption: 1);
    return (deckId, newNoteId, reviewedNoteId);
  }

  test('getNextStudyCard with filter=new returns only unstudied cards', () async {
    final (deckId, newNoteId, _) = await deckWithNewAndReviewed();

    final card = await db.getNextStudyCard(deckId, 'new');
    expect(card, isNotNull);
    expect(card!.id, newNoteId);
    expect(card.fsrsLastReview, isNull);
  });

  test('getNextStudyCard with filter=due excludes new and future-due cards', () async {
    final (deckId, _, _) = await deckWithNewAndReviewed();

    // The reviewed card was just rated Good → due in the future, not now.
    final card = await db.getNextStudyCard(deckId, 'due');
    expect(card, isNull);
  });

  test('getNextStudyCard with filter=due returns overdue reviewed cards', () async {
    final (deckId, _, reviewedNoteId) = await deckWithNewAndReviewed();

    // Force the reviewed card to be overdue.
    final reviewed = await db.getNoteById(reviewedNoteId);
    await db.restoreNoteFsrsState(
      reviewedNoteId,
      fsrsState: reviewed!.fsrsState,
      fsrsStep: reviewed.fsrsStep,
      fsrsStability: reviewed.fsrsStability,
      fsrsDifficulty: reviewed.fsrsDifficulty,
      fsrsDue: DateTime.now().toUtc().subtract(const Duration(days: 1)),
      fsrsLastReview: reviewed.fsrsLastReview,
    );

    final card = await db.getNextStudyCard(deckId, 'due');
    expect(card, isNotNull);
    expect(card!.id, reviewedNoteId);
    expect(card.fsrsLastReview, isNotNull);

    // The new card must still be excluded from the 'due' filter.
    final newCard = await db.getNextStudyCard(deckId, 'new');
    expect(newCard, isNotNull);
    expect(newCard!.fsrsLastReview, isNull);
  });

  test('getNextStudyCard default filter=all includes new cards', () async {
    final (deckId, newNoteId, _) = await deckWithNewAndReviewed();

    // Default (no filter) behaves like 'all': new cards are due immediately.
    final card = await db.getNextStudyCard(deckId);
    expect(card, isNotNull);
    expect(card!.id, newNoteId);

    final explicitAll = await db.getNextStudyCard(deckId, 'all');
    expect(explicitAll, isNotNull);
    expect(explicitAll!.id, newNoteId);
  });

  test('getNextStudyCard returns null when no cards match the filter', () async {
    final deckId = await db.createDeck('Empty Deck');
    final noteId = await db.createNote(
      deckId,
      question: 'Q',
      option1: 'A',
      option2: 'B',
      option3: 'C',
      option4: 'D',
      answer: 1,
    );
    await db.reviewCard(noteId: noteId, selectedOption: 1);

    // Only card is reviewed and not yet due → nothing for 'new' or 'due'.
    expect(await db.getNextStudyCard(deckId, 'new'), isNull);
    expect(await db.getNextStudyCard(deckId, 'due'), isNull);
  });
}
