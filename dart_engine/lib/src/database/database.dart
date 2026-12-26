import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import 'tables.dart';

part 'database.g.dart';
part 'models.dart';

/// Glyph core database — powered by Drift + SQLite.
///
/// Data classes are in `models.dart` (part file).
/// Query methods live here because Drift's analyzer cannot resolve
/// extension methods from `part` files across package boundaries.
@DriftDatabase(tables: [Decks, Notes, ReviewLogs])
class GlyphDatabase extends _$GlyphDatabase {
  GlyphDatabase(String dbPath) : super(_openConnection(dbPath));

  /// In-memory database — useful for tests.
  GlyphDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            await migrator.createTable(notes);
          }
          if (from < 3) {
            await migrator.deleteTable('notes');
            await migrator.createTable(notes);
          }
          if (from < 4) {
            await migrator.addColumn(notes, notes.fsrsState);
            await migrator.addColumn(notes, notes.fsrsStep);
            await migrator.addColumn(notes, notes.fsrsStability);
            await migrator.addColumn(notes, notes.fsrsDifficulty);
            await migrator.addColumn(notes, notes.fsrsDue);
            await migrator.addColumn(notes, notes.fsrsLastReview);
            await migrator.createTable(reviewLogs);
          }
          if (from < 5) {
            await migrator.addColumn(notes, notes.contentFormat);
          }
          if (from < 6) {
            await migrator.addColumn(notes, notes.imagePath);
          }
        },
      );

  /// FSRS scheduler instance — shared across all operations.
  final _scheduler = fsrs.Scheduler(enableFuzzing: false);

  // ---- Decks ----

  Future<int> createDeck(String name) {
    return into(decks).insert(DecksCompanion.insert(name: name.trim()));
  }

  Future<List<Deck>> getAllDecks() => select(decks).get();

  Stream<List<Deck>> watchAllDecks() => select(decks).watch();

  Future<Deck?> getDeckById(int id) {
    return (select(decks)..where((d) => d.id.equals(id))).getSingleOrNull();
  }

  Future<bool> updateDeck(int id, String name) {
    return (update(decks)..where((d) => d.id.equals(id)))
        .write(DecksCompanion(
          name: Value(name.trim()),
          updatedAt: Value(DateTime.now()),
        ))
        .then((rows) => rows > 0);
  }

  /// Deletes a deck and all its notes + review logs (manual cascade).
  Future<bool> deleteDeck(int id) {
    return transaction(() async {
      final noteIds = await (selectOnly(notes)
            ..addColumns([notes.id])
            ..where(notes.deckId.equals(id)))
          .map((row) => row.read(notes.id)!)
          .get();
      if (noteIds.isNotEmpty) {
        await (delete(reviewLogs)..where((r) => r.noteId.isIn(noteIds))).go();
      }
      await (delete(notes)..where((n) => n.deckId.equals(id))).go();
      final rows = await (delete(decks)..where((d) => d.id.equals(id))).go();
      return rows > 0;
    });
  }

  Future<List<Deck>> searchDecks(String query) {
    return (select(decks)..where((d) => d.name.like('%${query.trim()}%'))).get();
  }

  Future<List<DeckWithCount>> getDecksWithNoteCounts() async {
    final allDecks = await getAllDecks();
    final now = DateTime.now().toUtc();
    final allNotes = await select(notes).get();

    // Group notes by deck and compute counts
    final countMap = <int, int>{};
    final newMap = <int, int>{};
    final dueMap = <int, int>{};

    for (final note in allNotes) {
      final deckId = note.deckId;
      countMap[deckId] = (countMap[deckId] ?? 0) + 1;
      if (note.fsrsLastReview == null) {
        newMap[deckId] = (newMap[deckId] ?? 0) + 1;
      } else if (!note.fsrsDue.isAfter(now)) {
        dueMap[deckId] = (dueMap[deckId] ?? 0) + 1;
      }
    }

    return allDecks
        .map((d) => DeckWithCount(
              deck: d,
              noteCount: countMap[d.id] ?? 0,
              newCount: newMap[d.id] ?? 0,
              dueCount: dueMap[d.id] ?? 0,
            ))
        .toList();
  }

  Stream<List<DeckWithCount>> watchDecksWithNoteCounts() {
    // Watch a join of decks+notes so counts refresh when either table changes
    final query = select(decks).join([
      leftOuterJoin(notes, notes.deckId.equalsExp(decks.id)),
    ]);
    return query.watch().asyncMap((_) => getDecksWithNoteCounts());
  }

  // ---- Notes (MCQ) ----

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
    String? imagePath,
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
        imagePath: Value(imagePath?.trim()),
        fsrsDue: Value(DateTime.now().toUtc()),
      ),
    );
  }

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
    /// Image path is ALWAYS written (full-state semantics, unlike the
    /// patch-style fields above): pass the current value to keep it,
    /// null to clear the image. All call sites pass full note state.
    String? imagePath,
  }) {
    if (answer != null) {
      assert(answer >= 1 && answer <= 4, 'Answer must be between 1 and 4');
    }
    return (update(notes)..where((n) => n.id.equals(id)))
        .write(NotesCompanion(
          question: question != null ? Value(question.trim()) : const Value.absent(),
          option1: option1 != null ? Value(option1.trim()) : const Value.absent(),
          option2: option2 != null ? Value(option2.trim()) : const Value.absent(),
          option3: option3 != null ? Value(option3.trim()) : const Value.absent(),
          option4: option4 != null ? Value(option4.trim()) : const Value.absent(),
          answer: answer != null ? Value(answer) : const Value.absent(),
          explanation: explanation != null ? Value(explanation.trim()) : const Value.absent(),
          tags: tags != null ? Value(tags.trim()) : const Value.absent(),
          contentFormat: contentFormat != null ? Value(contentFormat) : const Value.absent(),
          imagePath: Value(imagePath?.trim()),
          updatedAt: Value(DateTime.now()),
        ))
        .then((rows) => rows > 0);
  }

  Future<bool> deleteNote(int id) {
    return transaction(() async {
      await (delete(reviewLogs)..where((r) => r.noteId.equals(id))).go();
      final rows = await (delete(notes)..where((n) => n.id.equals(id))).go();
      return rows > 0;
    });
  }

  Future<List<ReviewLog>> getReviewLogsForDeck(int deckId) async {
    final noteIds = (await getNotesForDeck(deckId)).map((n) => n.id).toList();
    if (noteIds.isEmpty) return [];
    return (select(reviewLogs)..where((r) => r.noteId.isIn(noteIds))).get();
  }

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
        .write(NotesCompanion(
          fsrsState: Value(fsrsState),
          fsrsStep: Value(fsrsStep),
          fsrsStability: Value(fsrsStability),
          fsrsDifficulty: Value(fsrsDifficulty),
          fsrsDue: Value(fsrsDue),
          fsrsLastReview: Value(fsrsLastReview),
        ))
        .then((rows) => rows > 0);
  }

  Future<int> countNotesInDeck(int deckId) {
    final countExp = notes.id.count();
    final query = selectOnly(notes)
      ..addColumns([countExp])
      ..where(notes.deckId.equals(deckId));
    return query.map((row) => row.read(countExp)!).getSingle();
  }

  // ---- FSRS-6 Study ----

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

  Future<DeckStudyStats> getDeckStudyStats(int deckId) async {
    final now = DateTime.now().toUtc();
    final allNotes = await getNotesForDeck(deckId);
    final total = allNotes.length;
    final newCount = allNotes.where((n) => n.fsrsLastReview == null).length;
    final dueCount = allNotes
        .where((n) => n.fsrsLastReview != null && !n.fsrsDue.isAfter(now))
        .length;
    return DeckStudyStats(total: total, newCount: newCount, dueCount: dueCount);
  }

  Future<DeckDetailedStats> getDeckDetailedStats(int deckId) async {
    final now = DateTime.now().toUtc();
    final allNotes = await getNotesForDeck(deckId);

    final newCount = allNotes.where((n) => n.fsrsLastReview == null).length;
    final learningCount = allNotes
        .where((n) =>
            n.fsrsLastReview != null && (n.fsrsState == 1 || n.fsrsState == 3))
        .length;
    final reviewCount = allNotes
        .where((n) => n.fsrsLastReview != null && n.fsrsState == 2)
        .length;
    final dueCount = allNotes
        .where((n) => n.fsrsLastReview != null && !n.fsrsDue.isAfter(now))
        .length;

    final reviewedNotes = allNotes.where((n) => n.fsrsStability != null).toList();
    final avgStability = reviewedNotes.isEmpty
        ? 0.0
        : reviewedNotes.map((n) => n.fsrsStability!).reduce((a, b) => a + b) /
            reviewedNotes.length;

    final noteIds = allNotes.map((n) => n.id).toList();
    final logs = noteIds.isEmpty
        ? <ReviewLog>[]
        : await (select(reviewLogs)..where((r) => r.noteId.isIn(noteIds))).get();

    final totalReviews = logs.length;
    final successfulReviews = logs.where((r) => r.rating >= 3).length;
    final retentionRate =
        totalReviews == 0 ? 0.0 : successfulReviews / totalReviews * 100;

    final reviewsPerDay = <String, int>{};
    for (var i = 29; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      reviewsPerDay[_dateKey(day)] = 0;
    }
    for (final log in logs) {
      final key = _dateKey(log.reviewedAt.toUtc());
      if (reviewsPerDay.containsKey(key)) {
        reviewsPerDay[key] = reviewsPerDay[key]! + 1;
      }
    }

    final dueForecast = <String, int>{};
    for (var i = 0; i < 7; i++) {
      final day = now.add(Duration(days: i));
      dueForecast[_dateKey(day)] = 0;
    }
    for (final note in allNotes) {
      if (note.fsrsLastReview == null) continue;
      final dueDay = note.fsrsDue.toUtc();
      final key = _dateKey(dueDay);
      if (dueForecast.containsKey(key)) {
        dueForecast[key] = dueForecast[key]! + 1;
      } else if (dueDay.isBefore(now)) {
        final todayKey = _dateKey(now);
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

  Future<List<Note>> getDueCards(int deckId) async {
    final now = DateTime.now().toUtc();
    final query = select(notes)
      ..where((n) =>
          n.deckId.equals(deckId) & n.fsrsDue.isSmallerOrEqualValue(now))
      ..orderBy([(n) => OrderingTerm.asc(n.fsrsDue)]);
    return query.get();
  }

  /// Reviews a card: applies the FSRS schedule update and logs the review.
  Future<ReviewResult> reviewCard({
    required int noteId,
    required int selectedOption,
    int? reviewDurationMs,
  }) async {
    final note = await getNoteById(noteId);
    if (note == null) throw ArgumentError('Note not found: $noteId');

    final correct = selectedOption == note.answer;
    final rating = correct ? fsrs.Rating.good : fsrs.Rating.again;
    final now = DateTime.now().toUtc();

    final card = _noteToFsrsCard(note);
    final stateBefore = card.state.value;
    final result = _scheduler.reviewCard(
      card,
      rating,
      reviewDateTime: now,
      reviewDuration: reviewDurationMs,
    );
    final updatedCard = result.card;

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

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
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
