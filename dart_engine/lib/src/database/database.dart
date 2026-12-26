import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'tables.dart';

part 'database.g.dart';

/// Glyph core database — powered by Drift + SQLite.
@DriftDatabase(tables: [Decks, Notes])
class GlyphDatabase extends _$GlyphDatabase {
  GlyphDatabase(String dbPath) : super(_openConnection(dbPath));

  /// In-memory database — useful for tests.
  GlyphDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 3;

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
        },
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

  /// Deletes a deck and all its notes (manual cascade).
  Future<bool> deleteDeck(int id) {
    return transaction(() async {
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
            updatedAt: Value(DateTime.now()),
          ),
        )
        .then((rows) => rows > 0);
  }

  Future<bool> deleteNote(int id) {
    return (delete(notes)..where((n) => n.id.equals(id)))
        .go()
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
