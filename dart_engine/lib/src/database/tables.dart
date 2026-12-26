import 'package:drift/drift.dart';

/// Decks table — stores flashcard decks.
/// Each deck has an id, a name, and holds many Notes.
class Decks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Notes table — multiple-choice questions belonging to a deck.
///
/// Each note is an MCQ with:
/// - A question text
/// - Four options (option1..option4)
/// - An answer index (1-4) pointing to the correct option
/// - An optional explanation
/// - Optional tags (comma-separated)
class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Foreign key → the deck this note belongs to.
  /// Cascade delete is handled in [GlyphDatabase.deleteDeck].
  IntColumn get deckId => integer()();

  TextColumn get question => text()();

  TextColumn get option1 => text()();
  TextColumn get option2 => text()();
  TextColumn get option3 => text()();
  TextColumn get option4 => text()();

  /// Correct answer index — must be 1, 2, 3, or 4.
  IntColumn get answer => integer()();

  /// Optional explanation shown after answering.
  TextColumn get explanation => text().nullable()();

  /// Optional comma-separated tags.
  TextColumn get tags => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
