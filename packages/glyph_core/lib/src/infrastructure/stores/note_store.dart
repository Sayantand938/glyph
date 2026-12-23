/// Note CRUD, validation, and tag writing for the Drift backend.
library;

import 'package:drift/drift.dart';

import '../../application/api_failure.dart';
import '../../application/contract.dart';
import '../../application/validation.dart';
import '../../domain/note.dart';
import '../database.dart' as db;
import '../query_helpers.dart';
import '../row_mappers.dart';

/// Note operations: list, create, update, delete. Owns note input
/// validation and the note→tag join writing.
class NoteStore {
  const NoteStore(this._db);

  final db.GlyphDatabase _db;

  Future<NoteList> listNotes(int deckId) async {
    await requireDeck(_db, deckId);
    final rows = await (_db.select(_db.notes)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
    final tags = await tagsByNoteId(_db, {for (final r in rows) r.id});
    final items = [for (final r in rows) toNote(r, tags: tags[r.id] ?? '')];
    return NoteList(items: items, totalItems: items.length);
  }

  Future<Note> createNote(int deckId, NoteInput input) async {
    // Validate everything before touching the database.
    final v = validateNoteInput(input);

    return _db.transaction(() async {
      await requireDeck(_db, deckId);
      final now = DateTime.now().toUtc();

      final noteId = await _db.into(_db.notes).insert(
            db.NotesCompanion.insert(
              deckId: deckId,
              question: v.question,
              option1: v.option1,
              option2: v.option2,
              option3: v.option3,
              option4: v.option4,
              answer: v.answer,
              explanation: v.explanation,
              createdAt: now,
            ),
          );

      // Tags are normalized into tags + note_tags rows (v6).
      await _writeNoteTags(noteId, v.tags);

      // Card generation: 1 note -> 1 card, for now. Backend-owned rule.
      // A new card carries a zeroed FSRS state and is due immediately.
      await _db.into(_db.cards).insert(
            db.CardsCompanion.insert(
              noteId: noteId,
              deckId: deckId,
              createdAt: now,
              stability: 0,
              difficulty: 0,
              stabilityFast: 0,
              due: now,
              reps: 0,
              lapses: 0,
            ),
          );

      return Note(
        id: noteId,
        deckId: deckId,
        question: v.question,
        option1: v.option1,
        option2: v.option2,
        option3: v.option3,
        option4: v.option4,
        answer: v.answer,
        explanation: v.explanation,
        tags: splitTags(v.tags).join(','),
        createdAt: now,
      );
    });
  }

  Future<Note> updateNote(int noteId, NoteInput input) async {
    final v = validateNoteInput(input);

    return _db.transaction(() async {
      final existing = await (_db.select(_db.notes)
            ..where((t) => t.id.equals(noteId)))
          .getSingleOrNull();
      if (existing == null) {
        throw ApiFailure(404, 'Note $noteId not found', field: 'noteId');
      }

      await (_db.update(_db.notes)..where((t) => t.id.equals(noteId))).write(
        db.NotesCompanion(
          question: Value(v.question),
          option1: Value(v.option1),
          option2: Value(v.option2),
          option3: Value(v.option3),
          option4: Value(v.option4),
          answer: Value(v.answer),
          explanation: Value(v.explanation),
        ),
      );
      await _writeNoteTags(noteId, v.tags);

      // The card's FSRS state is deliberately untouched: editing content
      // never resets review progress.
      return Note(
        id: noteId,
        deckId: existing.deckId,
        question: v.question,
        option1: v.option1,
        option2: v.option2,
        option3: v.option3,
        option4: v.option4,
        answer: v.answer,
        explanation: v.explanation,
        tags: splitTags(v.tags).join(','),
        createdAt: existing.createdAt,
      );
    });
  }

  Future<void> deleteNote(int noteId) async {
    final existing = await (_db.select(_db.notes)
          ..where((t) => t.id.equals(noteId)))
        .getSingleOrNull();
    if (existing == null) {
      throw ApiFailure(404, 'Note $noteId not found', field: 'noteId');
    }
    await _db.transaction(() async {
      final cardIds = await (_db.selectOnly(_db.cards)
            ..addColumns([_db.cards.id])
            ..where(_db.cards.noteId.equals(noteId)))
          .map((r) => r.read(_db.cards.id)!)
          .get();
      if (cardIds.isNotEmpty) {
        await (_db.delete(_db.reviewLog)
              ..where((t) => t.cardId.isIn(cardIds)))
            .go();
      }
      await (_db.delete(_db.noteTags)
            ..where((t) => t.noteId.equals(noteId)))
          .go();
      await (_db.delete(_db.cards)
            ..where((t) => t.noteId.equals(noteId)))
          .go();
      await (_db.delete(_db.notes)..where((t) => t.id.equals(noteId))).go();
    });
  }

  /// Validates and normalizes every field of [input]. Shared by
  /// [createNote] and [updateNote] so both paths enforce identical
  /// rules. Throws [ApiFailure] (400) with the field name on refusal.
  static ({
    String question,
    String option1,
    String option2,
    String option3,
    String option4,
    int answer,
    String explanation,
    String tags,
  }) validateNoteInput(NoteInput input) {
    final tags = normalizeOptionalNoteText(
      input.tags,
      field: 'tags',
      label: 'Tags',
      maxLength: NoteRules.tagsMaxLength,
    );
    validateTagNames(tags);
    return (
      question: normalizeRequiredNoteText(
        input.question,
        field: 'question',
        label: 'Question',
      ),
      option1: normalizeRequiredNoteText(
        input.option1,
        field: 'option_1',
        label: 'Option 1',
      ),
      option2: normalizeRequiredNoteText(
        input.option2,
        field: 'option_2',
        label: 'Option 2',
      ),
      option3: normalizeRequiredNoteText(
        input.option3,
        field: 'option_3',
        label: 'Option 3',
      ),
      option4: normalizeRequiredNoteText(
        input.option4,
        field: 'option_4',
        label: 'Option 4',
      ),
      answer: normalizeAnswer(input.answer),
      explanation: normalizeOptionalNoteText(
        input.explanation,
        field: 'explanation',
        label: 'Explanation',
        maxLength: NoteRules.textFieldMaxLength,
      ),
      tags: tags,
    );
  }

  /// Replaces a note's tag joins with the normalized names from a
  /// comma-separated string. Finds or creates each tag row. Must run
  /// inside the note's transaction.
  Future<void> _writeNoteTags(int noteId, String tagsRaw) async {
    await (_db.delete(_db.noteTags)..where((t) => t.noteId.equals(noteId)))
        .go();
    for (final name in splitTags(tagsRaw)) {
      var tag = await (_db.select(_db.tags)
            ..where((t) => t.name.lower().equals(name.toLowerCase())))
          .getSingleOrNull();
      if (tag == null) {
        final id = await _db.into(_db.tags).insert(
              db.TagsCompanion.insert(name: name),
              mode: InsertMode.insertOrIgnore,
            );
        tag = await (_db.select(_db.tags)..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        tag ??= await (_db.select(_db.tags)
              ..where((t) => t.name.lower().equals(name.toLowerCase())))
            .getSingle();
      }
      await _db.into(_db.noteTags).insert(
            db.NoteTagsCompanion.insert(noteId: noteId, tagId: tag.id),
            mode: InsertMode.insertOrIgnore,
          );
    }
  }
}
