import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import 'tables.dart';

part 'database.g.dart';

/// Glyph core database — powered by Drift + SQLite.
@DriftDatabase(tables: [Decks, Notes, ReviewLogs])
class GlyphDatabase extends _$GlyphDatabase {
  GlyphDatabase(String dbPath) : super(_openConnection(dbPath));

  /// In-memory database — useful for tests.
  GlyphDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            await migrator.createTable(notes);
          }
          if (from < 3) {
            // v2→v3: Notes schema changed from front/back to MCQ fields.
            // Drop and recreate (early development, no production data).
            await migrator.deleteTable('notes');
            await migrator.createTable(notes);
          }
          if (from < 4) {
            // v3→v4: Add FSRS-6 scheduling columns to notes + review_logs table.
            await migrator.addColumn(notes, notes.fsrsState);
            await migrator.addColumn(notes, notes.fsrsStep);
            await migrator.addColumn(notes, notes.fsrsStability);
            await migrator.addColumn(notes, notes.fsrsDifficulty);
            await migrator.addColumn(notes, notes.fsrsDue);
            await migrator.addColumn(notes, notes.fsrsLastReview);
            await migrator.createTable(reviewLogs);
          }
          if (from < 5) {
            // v4→v5: Add contentFormat column for markdown/LaTeX rendering.
            await migrator.addColumn(notes, notes.contentFormat);
          }
        },
      );

  /// FSRS scheduler instance — shared across all operations.
  final _scheduler = fsrs.Scheduler(
    enableFuzzing: false, // Deterministic scheduling for consistency
  );

  // ---- Decks ----

  Future<int> createDeck(String name) {
    return into(decks).insert(
      DecksCompanion.insert(name: name.trim()),
    );
  }

  Future<List<Deck>> getAllDecks() => select(decks).get();

  Stream<List<Deck>> watchAllDecks() => select(decks).watch();

  Future<Deck?> getDeckById(int id) {
    return (select(decks)..where((d) => d.id.equals(id))).getSingleOrNull();
  }

  Future<bool> updateDeck(int id, String name) {
    return (update(decks)..where((d) => d.id.equals(id)))
        .write(
          DecksCompanion(
            name: Value(name.trim()),
            updatedAt: Value(DateTime.now()),
          ),
        )
        .then((rows) => rows > 0);
  }

  /// Deletes a deck and all its notes + review logs (manual cascade).
  Future<bool> deleteDeck(int id) {
    return transaction(() async {
      // Delete review logs for all notes in this deck
      final noteIds = await (selectOnly(notes)
            ..addColumns([notes.id])
            ..where(notes.deckId.equals(id)))
          .map((row) => row.read(notes.id)!)
          .get();
      if (noteIds.isNotEmpty) {
        await (delete(reviewLogs)..where((r) => r.noteId.isIn(noteIds))).go();
      }
      await (delete(notes)..where((n) => n.deckId.equals(id))).go();
      final rows =
          await (delete(decks)..where((d) => d.id.equals(id))).go();
      return rows > 0;
    });
  }

  Future<List<Deck>> searchDecks(String query) {
    return (select(decks)..where((d) => d.name.like('%${query.trim()}%'))).get();
  }

  // ---- Notes (MCQ) ----

  /// Creates a multiple-choice note in a deck.
  /// [answer] must be 1, 2, 3, or 4.
  Future<int> createNote(
    int deckId, {
    required String question,
    required String option1,
    required String option2,
    required String option3,
    required String option4,
    required int answer,
    String? explanation,
    String? tags,
    String contentFormat = 'markdown',
  }) {
    assert(answer >= 1 && answer <= 4, 'Answer must be between 1 and 4');
    return into(notes).insert(
      NotesCompanion.insert(
        deckId: deckId,
        question: question.trim(),
        option1: option1.trim(),
        option2: option2.trim(),
        option3: option3.trim(),
        option4: option4.trim(),
        answer: answer,
        explanation: Value(explanation?.trim()),
        tags: Value(tags?.trim()),
        contentFormat: Value(contentFormat),
        fsrsDue: Value(DateTime.now().toUtc()),
      ),
    );
  }

  /// All notes belonging to a specific deck.
  Future<List<Note>> getNotesForDeck(int deckId) {
    return (select(notes)..where((n) => n.deckId.equals(deckId))).get();
  }

  Stream<List<Note>> watchNotesForDeck(int deckId) {
    return (select(notes)..where((n) => n.deckId.equals(deckId))).watch();
  }

  Future<Note?> getNoteById(int id) {
    return (select(notes)..where((n) => n.id.equals(id))).getSingleOrNull();
  }

  Future<bool> updateNote(
    int id, {
    String? question,
    String? option1,
    String? option2,
    String? option3,
    String? option4,
    int? answer,
    String? explanation,
    String? tags,
    String? contentFormat,
  }) {
    if (answer != null) {
      assert(answer >= 1 && answer <= 4, 'Answer must be between 1 and 4');
    }
    return (update(notes)..where((n) => n.id.equals(id)))
        .write(
          NotesCompanion(
            question: question != null ? Value(question.trim()) : const Value.absent(),
            option1: option1 != null ? Value(option1.trim()) : const Value.absent(),
            option2: option2 != null ? Value(option2.trim()) : const Value.absent(),
            option3: option3 != null ? Value(option3.trim()) : const Value.absent(),
            option4: option4 != null ? Value(option4.trim()) : const Value.absent(),
            answer: answer != null ? Value(answer) : const Value.absent(),
            explanation: explanation != null ? Value(explanation.trim()) : const Value.absent(),
            tags: tags != null ? Value(tags.trim()) : const Value.absent(),
            contentFormat: contentFormat != null ? Value(contentFormat) : const Value.absent(),
            updatedAt: Value(DateTime.now()),
          ),
        )
        .then((rows) => rows > 0);
  }

  Future<bool> deleteNote(int id) {
    return transaction(() async {
      await (delete(reviewLogs)..where((r) => r.noteId.equals(id))).go();
      final rows = await (delete(notes)..where((n) => n.id.equals(id))).go();
      return rows > 0;
    });
  }

  /// Gets all review logs for notes in a deck (for export/backup).
  Future<List<ReviewLog>> getReviewLogsForDeck(int deckId) async {
    final noteIds = (await getNotesForDeck(deckId)).map((n) => n.id).toList();
    if (noteIds.isEmpty) return [];
    return (select(reviewLogs)..where((r) => r.noteId.isIn(noteIds))).get();
  }

  /// Inserts a review log entry (for import/restore).
  Future<void> insertReviewLog({
    required int noteId,
    required int rating,
    required DateTime reviewedAt,
    int? reviewDurationMs,
    required int stateBefore,
    required int stateAfter,
  }) async {
    await into(reviewLogs).insert(
      ReviewLogsCompanion.insert(
        noteId: noteId,
        rating: rating,
        reviewedAt: Value(reviewedAt),
        reviewDurationMs: Value(reviewDurationMs),
        stateBefore: stateBefore,
        stateAfter: stateAfter,
      ),
    );
  }

  /// Restores FSRS scheduling state on a note (for import/restore).
  Future<bool> restoreNoteFsrsState(
    int noteId, {
    required int fsrsState,
    int? fsrsStep,
    double? fsrsStability,
    double? fsrsDifficulty,
    required DateTime fsrsDue,
    DateTime? fsrsLastReview,
  }) {
    return (update(notes)..where((n) => n.id.equals(noteId)))
        .write(
          NotesCompanion(
            fsrsState: Value(fsrsState),
            fsrsStep: Value(fsrsStep),
            fsrsStability: Value(fsrsStability),
            fsrsDifficulty: Value(fsrsDifficulty),
            fsrsDue: Value(fsrsDue),
            fsrsLastReview: Value(fsrsLastReview),
          ),
        )
        .then((rows) => rows > 0);
  }

  /// Count of notes in a deck.
  Future<int> countNotesInDeck(int deckId) {
    final countExp = notes.id.count();
    final query = selectOnly(notes)
      ..addColumns([countExp])
      ..where(notes.deckId.equals(deckId));
    return query.map((row) => row.read(countExp)!).getSingle();
  }

  /// All decks with their note counts, for display in the deck list.
  Future<List<DeckWithCount>> getDecksWithNoteCounts() async {
    final allDecks = await getAllDecks();
    final countExp = notes.id.count();
    final query = selectOnly(notes)
      ..addColumns([notes.deckId, countExp])
      ..groupBy([notes.deckId]);
    final rows = await query.get();
    final countMap = <int, int>{};
    for (final row in rows) {
      countMap[row.read(notes.deckId)!] = row.read(countExp)!;
    }
    return allDecks
        .map((d) => DeckWithCount(deck: d, noteCount: countMap[d.id] ?? 0))
        .toList();
  }

  /// Stream of all decks with their note counts.
  Stream<List<DeckWithCount>> watchDecksWithNoteCounts() {
    return watchAllDecks().asyncMap((_) => getDecksWithNoteCounts());
  }

  // ---- FSRS-6 Study ----

  /// Converts a Note row to an FSRS Card for scheduling.
  fsrs.Card _noteToFsrsCard(Note note) {
    return fsrs.Card(
      cardId: note.id,
      state: fsrs.State.fromValue(note.fsrsState),
      step: note.fsrsStep,
      stability: note.fsrsStability,
      difficulty: note.fsrsDifficulty,
      due: note.fsrsDue,
      lastReview: note.fsrsLastReview,
    );
  }

  /// Gets study statistics for a deck: total, new (never studied), due (scheduled <= now).
  Future<DeckStudyStats> getDeckStudyStats(int deckId) async {
    final now = DateTime.now().toUtc();
    final allNotes = await getNotesForDeck(deckId);
    final total = allNotes.length;
    final newCount = allNotes.where((n) => n.fsrsLastReview == null).length;
    final dueCount = allNotes
        .where((n) =>
            n.fsrsLastReview != null &&
            !n.fsrsDue.isAfter(now))
        .length;
    return DeckStudyStats(total: total, newCount: newCount, dueCount: dueCount);
  }

  /// Gets detailed statistics for a deck: card state distribution, retention
  /// rate, reviews per day (last 30 days), due forecast (next 7 days),
  /// and average FSRS stability.
  Future<DeckDetailedStats> getDeckDetailedStats(int deckId) async {
    final now = DateTime.now().toUtc();
    final allNotes = await getNotesForDeck(deckId);

    // Card state distribution
    final newCount = allNotes.where((n) => n.fsrsLastReview == null).length;
    final learningCount = allNotes
        .where((n) =>
            n.fsrsLastReview != null &&
            (n.fsrsState == 1 || n.fsrsState == 3))
        .length;
    final reviewCount = allNotes
        .where((n) => n.fsrsLastReview != null && n.fsrsState == 2)
        .length;
    final dueCount = allNotes
        .where((n) =>
            n.fsrsLastReview != null && !n.fsrsDue.isAfter(now))
        .length;

    // Average stability (reviewed cards only)
    final reviewedNotes =
        allNotes.where((n) => n.fsrsStability != null).toList();
    final avgStability = reviewedNotes.isEmpty
        ? 0.0
        : reviewedNotes
                .map((n) => n.fsrsStability!)
                .reduce((a, b) => a + b) /
            reviewedNotes.length;

    // Review logs for this deck's notes
    final noteIds = allNotes.map((n) => n.id).toList();
    final logs = noteIds.isEmpty
        ? <ReviewLog>[]
        : await (select(reviewLogs)
              ..where((r) => r.noteId.isIn(noteIds)))
            .get();

    // Retention rate: % of reviews with rating >= 3 (good/easy)
    final totalReviews = logs.length;
    final successfulReviews = logs.where((r) => r.rating >= 3).length;
    final retentionRate = totalReviews == 0
        ? 0.0
        : successfulReviews / totalReviews * 100;

    // Reviews per day (last 30 days)
    final reviewsPerDay = <String, int>{};
    for (var i = 29; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final key =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      reviewsPerDay[key] = 0;
    }
    for (final log in logs) {
      final d = log.reviewedAt.toUtc();
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      if (reviewsPerDay.containsKey(key)) {
        reviewsPerDay[key] = reviewsPerDay[key]! + 1;
      }
    }

    // Due forecast (next 7 days)
    final dueForecast = <String, int>{};
    for (var i = 0; i < 7; i++) {
      final day = now.add(Duration(days: i));
      final key =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      dueForecast[key] = 0;
    }
    for (final note in allNotes) {
      if (note.fsrsLastReview == null) continue; // skip new cards
      final dueDay = note.fsrsDue.toUtc();
      final key =
          '${dueDay.year}-${dueDay.month.toString().padLeft(2, '0')}-${dueDay.day.toString().padLeft(2, '0')}';
      if (dueForecast.containsKey(key)) {
        dueForecast[key] = dueForecast[key]! + 1;
      } else if (dueDay.isBefore(now)) {
        // Overdue — count in today's bucket
        final todayKey =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        dueForecast[todayKey] = dueForecast[todayKey]! + 1;
      }
    }

    return DeckDetailedStats(
      total: allNotes.length,
      newCount: newCount,
      learningCount: learningCount,
      reviewCount: reviewCount,
      dueCount: dueCount,
      totalReviews: totalReviews,
      retentionRate: retentionRate,
      avgStability: avgStability,
      reviewsPerDay: reviewsPerDay,
      dueForecast: dueForecast,
    );
  }

  /// Gets the next due card in a deck for study.
  /// Returns null if no cards match the filter.
  ///
  /// [filter] controls which cards are eligible:
  /// - 'all' (default): any due card, including new (never studied) cards
  /// - 'new': only cards never studied (fsrsLastReview == null)
  /// - 'due': only previously studied cards whose due date has passed
  ///   (fsrsLastReview != null AND fsrsDue <= now)
  /// Unknown values fall back to 'all'.
  Future<Note?> getNextStudyCard(int deckId, [String filter = 'all']) async {
    final now = DateTime.now().toUtc();
    final query = select(notes)
      ..where((n) {
        final inDeck = n.deckId.equals(deckId);
        return switch (filter) {
          'new' => inDeck & n.fsrsLastReview.isNull(),
          'due' => inDeck &
              n.fsrsLastReview.isNotNull() &
              n.fsrsDue.isSmallerOrEqualValue(now),
          _ => inDeck & n.fsrsDue.isSmallerOrEqualValue(now),
        };
      })
      ..orderBy([(n) => OrderingTerm.asc(n.fsrsDue)])
      ..limit(1);
    return query.getSingleOrNull();
  }

  /// Gets all due cards in a deck (for session planning).
  Future<List<Note>> getDueCards(int deckId) async {
    final now = DateTime.now().toUtc();
    final query = select(notes)
      ..where((n) =>
          n.deckId.equals(deckId) & n.fsrsDue.isSmallerOrEqualValue(now))
      ..orderBy([(n) => OrderingTerm.asc(n.fsrsDue)]);
    return query.get();
  }

  /// Reviews a card: applies the FSRS schedule update and logs the review.
  ///
  /// [selectedOption] is 1-4 (which option the user clicked).
  /// Returns the review result with correctness feedback and updated card.
  ///
  /// Rating is auto-set: correct → Good (3), wrong → Again (1).
  Future<ReviewResult> reviewCard({
    required int noteId,
    required int selectedOption,
    int? reviewDurationMs,
  }) async {
    final note = await getNoteById(noteId);
    if (note == null) {
      throw ArgumentError('Note not found: $noteId');
    }

    final correct = selectedOption == note.answer;
    final rating = correct ? fsrs.Rating.good : fsrs.Rating.again;
    final now = DateTime.now().toUtc();

    // Convert DB row → FSRS Card → schedule → back to DB
    final card = _noteToFsrsCard(note);
    final stateBefore = card.state.value;
    final result = _scheduler.reviewCard(
      card,
      rating,
      reviewDateTime: now,
      reviewDuration: reviewDurationMs,
    );
    final updatedCard = result.card;

    // Persist updated FSRS state
    await (update(notes)..where((n) => n.id.equals(noteId))).write(
      NotesCompanion(
        fsrsState: Value(updatedCard.state.value),
        fsrsStep: Value(updatedCard.step),
        fsrsStability: Value(updatedCard.stability),
        fsrsDifficulty: Value(updatedCard.difficulty),
        fsrsDue: Value(updatedCard.due),
        fsrsLastReview: Value(updatedCard.lastReview),
        updatedAt: Value(now),
      ),
    );

    // Log the review
    await into(reviewLogs).insert(
      ReviewLogsCompanion.insert(
        noteId: noteId,
        rating: rating.value,
        reviewedAt: Value(now),
        reviewDurationMs: Value(reviewDurationMs),
        stateBefore: stateBefore,
        stateAfter: updatedCard.state.value,
      ),
    );

    return ReviewResult(
      noteId: noteId,
      correct: correct,
      correctAnswer: note.answer,
      selectedOption: selectedOption,
      rating: rating.value,
      newDue: updatedCard.due,
      newState: updatedCard.state.value,
      stability: updatedCard.stability,
      difficulty: updatedCard.difficulty,
      explanation: note.explanation,
    );
  }
}

/// A deck paired with its note count — used in the deck list UI.
class DeckWithCount {
  final Deck deck;
  final int noteCount;

  const DeckWithCount({required this.deck, required this.noteCount});
}

/// Study statistics for a deck.
class DeckStudyStats {
  final int total;
  final int newCount;
  final int dueCount;

  const DeckStudyStats({
    required this.total,
    required this.newCount,
    required this.dueCount,
  });
}

/// Detailed statistics for a deck — used by the deck info screen.
class DeckDetailedStats {
  final int total;
  final int newCount;
  final int learningCount;
  final int reviewCount;
  final int dueCount;
  final int totalReviews;
  final double retentionRate;
  final double avgStability;
  final Map<String, int> reviewsPerDay; // ISO date → count (last 30 days)
  final Map<String, int> dueForecast; // ISO date → count (next 7 days)

  const DeckDetailedStats({
    required this.total,
    required this.newCount,
    required this.learningCount,
    required this.reviewCount,
    required this.dueCount,
    required this.totalReviews,
    required this.retentionRate,
    required this.avgStability,
    required this.reviewsPerDay,
    required this.dueForecast,
  });
}

/// Result of reviewing a single card.
class ReviewResult {
  final int noteId;
  final bool correct;
  final int correctAnswer;
  final int selectedOption;
  final int rating; // 1=again, 3=good
  final DateTime newDue;
  final int newState;
  final double? stability;
  final double? difficulty;
  final String? explanation;

  const ReviewResult({
    required this.noteId,
    required this.correct,
    required this.correctAnswer,
    required this.selectedOption,
    required this.rating,
    required this.newDue,
    required this.newState,
    this.stability,
    this.difficulty,
    this.explanation,
  });
}

LazyDatabase _openConnection(String dbPath) {
  return LazyDatabase(() async {
    final file = File(dbPath);
    final dir = file.parent;
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return NativeDatabase.createInBackground(file);
  });
}
