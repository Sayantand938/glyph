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
///
/// FSRS-6 scheduling fields track the spaced-repetition state of each note.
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

  /// Content format for rendering: 'plain', 'markdown' (default).
  /// Markdown supports LaTeX math via $...$ (inline) and $$...$$ (block).
  TextColumn get contentFormat =>
      text().withDefault(const Constant('markdown'))();

  /// Optional image attached to the note.
  ///
  /// Stores only the RELATIVE path into the monorepo's data/media/ folder
  /// (e.g. 'media/a1b2c3.png') — the image bytes live on disk, never as
  /// blobs in the database. Null when the note has no image.
  TextColumn get imagePath => text().nullable()();

  // ---- FSRS-6 scheduling state ----

  /// FSRS card state: 1=learning, 2=review, 3=relearning.
  /// New cards start at 1 (learning) with step=0.
  IntColumn get fsrsState => integer().withDefault(const Constant(1))();

  /// Learning/relearning step index (null when in review state).
  IntColumn get fsrsStep => integer().nullable()();

  /// FSRS stability parameter (memory strength, in days).
  RealColumn get fsrsStability => real().nullable()();

  /// FSRS difficulty parameter (1.0–10.0).
  RealColumn get fsrsDifficulty => real().nullable()();

  /// When this card is next due for review.
  /// Default is epoch (1970) so ALTER TABLE migrations work with constant defaults.
  /// New notes get fsrsDue set explicitly to now in createNote.
  DateTimeColumn get fsrsDue => dateTime().withDefault(
        Constant(DateTime.fromMillisecondsSinceEpoch(0, isUtc: true)),
      )();

  /// When this card was last reviewed (null = never studied = "new").
  DateTimeColumn get fsrsLastReview => dateTime().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Review logs — history of every card review for FSRS tracking.
class ReviewLogs extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The note that was reviewed.
  IntColumn get noteId => integer()();

  /// Rating given: 1=again, 2=hard, 3=good, 4=easy.
  IntColumn get rating => integer()();

  /// When the review happened.
  DateTimeColumn get reviewedAt => dateTime().withDefault(currentDateAndTime)();

  /// How long the review took (milliseconds), if tracked.
  IntColumn get reviewDurationMs => integer().nullable()();

  /// FSRS state before the review (1=learning, 2=review, 3=relearning).
  IntColumn get stateBefore => integer()();

  /// FSRS state after the review.
  IntColumn get stateAfter => integer()();
}
