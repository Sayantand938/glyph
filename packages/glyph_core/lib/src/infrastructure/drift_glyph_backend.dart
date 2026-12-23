/// Drift/SQLite implementation of the [GlyphBackend] contract.
///
/// This is the only place SQL lives. All rule enforcement (validation,
/// uniqueness, card generation) happens here — clients never re-implement
/// it. Errors surface as [ApiFailure] with stable codes and field names.
library;

import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../domain/card.dart';
import '../domain/deck.dart';
import '../domain/fsrs.dart';
import '../domain/fsrs_optimizer.dart';
import '../domain/note.dart';
import '../application/api_failure.dart';
import '../application/contract.dart';
import '../application/facade.dart';
import '../application/search/query_ast.dart';
import '../application/search/query_evaluator.dart';
import '../application/search/query_parser.dart';
import '../application/validation.dart';
import 'database.dart' as db;
import 'deck_stats.dart';
import 'row_mappers.dart';

/// [GlyphBackend] backed by a Drift database.
class DriftGlyphBackend implements GlyphBackend {
  DriftGlyphBackend(this._db);

  final db.GlyphDatabase _db;

  /// AppSettings keys (v6 schema).
  static const _fsrsWeightsKey = 'fsrs_weights';
  static const _fsrsLastResultKey = 'fsrs_last_result';

  // Fuzz needs an RNG; the production backend always provides one so
  // due dates decorrelate (Anki-style). Rebuilt with the stored
  // optimized weights once they are loaded (or after an optimization
  // run) — see [_ensureWeightsLoaded].
  Scheduler _scheduler = Scheduler(random: math.Random());
  bool _weightsLoaded = false;

  /// Loads stored optimized weights into the scheduler, once. Called
  /// before every scheduling decision; after the first call it is a
  /// no-op.
  Future<void> _ensureWeightsLoaded() async {
    if (_weightsLoaded) return;
    _weightsLoaded = true;
    final weights = await _readStoredWeights();
    if (weights != null) {
      _scheduler = Scheduler(
        fsrs: Fsrs(weights),
        random: math.Random(),
      );
    }
  }

  Future<List<double>?> _readStoredWeights() async {
    final row = await (_db.select(_db.appSettings)
          ..where((t) => t.key.equals(_fsrsWeightsKey)))
        .getSingleOrNull();
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.value);
      if (decoded is List && decoded.length == 34) {
        return [for (final e in decoded) (e as num).toDouble()];
      }
    } on FormatException {
      // Corrupt settings row — fall back to defaults.
    }
    return null;
  }

  @override
  Limits get limits => const Limits(
        deckNameMaxLength: DeckRules.nameMaxLength,
        noteFieldMaxLength: NoteRules.textFieldMaxLength,
        noteTagsMaxLength: NoteRules.tagsMaxLength,
        answerOptionCount: NoteRules.answerOptionCount,
        desiredRetention: CardRules.desiredRetention,
        minIntervalDays: CardRules.minIntervalDays,
        leechLimit: CardRules.leechLimit,
        fsrsOptimizationMinReviews: fsrsOptimizationMinReviews,
      );

  @override
  Future<DeckList> listDecks() async {
    final rows = await (_db.select(_db.decks)
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
    final stats = await fetchDeckStats(_db, DateTime.now().toUtc());
    final items = [
      for (final r in rows)
        DeckSummary(
          deck: Deck(id: r.id, name: r.name, createdAt: r.createdAt),
          totalCount: stats[r.id]?.total ?? 0,
          newCount: stats[r.id]?.isNew ?? 0,
          dueCount: stats[r.id]?.due ?? 0,
          learnedCount: stats[r.id]?.learned ?? 0,
        ),
    ];
    return DeckList(items: items, totalItems: items.length);
  }

  @override
  Future<DeckDetail> getDeck(int id) async {
    final row = await (_db.select(_db.decks)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) {
      throw ApiFailure(404, 'Deck $id not found', field: 'deckId');
    }

    final noteCountExp = _db.notes.id.count();
    final noteQuery = _db.selectOnly(_db.notes)..addColumns([noteCountExp]);
    noteQuery.where(_db.notes.deckId.equals(id));
    final noteCount = (await noteQuery.getSingle()).read(noteCountExp) ?? 0;

    final cardCountExp = _db.cards.id.count();
    final cardQuery = _db.selectOnly(_db.cards)..addColumns([cardCountExp]);
    cardQuery.where(_db.cards.deckId.equals(id));
    final cardCount = (await cardQuery.getSingle()).read(cardCountExp) ?? 0;

    return DeckDetail(
      deck: Deck(id: row.id, name: row.name, createdAt: row.createdAt),
      noteCount: noteCount,
      cardCount: cardCount,
    );
  }

  @override
  Future<DeckStatsDetail> getDeckStats(int deckId) async {
    await _requireDeck(deckId);
    await _ensureWeightsLoaded();
    return fetchDeckStatsDetail(
      _db,
      deckId,
      DateTime.now().toUtc(),
      _scheduler.fsrs,
    );
  }

  @override
  Future<NoteList> listNotes(int deckId) async {
    await _requireDeck(deckId);
    final rows = await (_db.select(_db.notes)
          ..where((t) => t.deckId.equals(deckId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
    final tags = await _tagsByNoteId({for (final r in rows) r.id});
    final items = [for (final r in rows) toNote(r, tags: tags[r.id] ?? '')];
    return NoteList(items: items, totalItems: items.length);
  }

  @override
  Future<Deck> createDeck(String rawName) async {
    final name = normalizeDeckName(rawName);

    final existing = await (_db.select(_db.decks)
          ..where((t) => t.name.equals(name)))
        .getSingleOrNull();
    if (existing != null) {
      throw ApiFailure(409, 'A deck named "$name" already exists',
          field: 'name');
    }

    final now = DateTime.now().toUtc();
    try {
      final id = await _db.into(_db.decks).insert(
            db.DecksCompanion.insert(
              name: name,
              createdAt: now,
            ),
          );
      return Deck(id: id, name: name, createdAt: now);
    } on Object catch (e) {
      // Race-safe: the unique index is the final arbiter.
      if (_isUniqueViolation(e)) {
        throw ApiFailure(409, 'A deck named "$name" already exists',
            field: 'name');
      }
      rethrow;
    }
  }

  @override
  Future<Deck> renameDeck(int deckId, String rawName) async {
    final name = normalizeDeckName(rawName);
    final row = await (_db.select(_db.decks)
          ..where((t) => t.id.equals(deckId)))
        .getSingleOrNull();
    if (row == null) {
      throw ApiFailure(404, 'Deck $deckId not found', field: 'deckId');
    }
    final dupe = await (_db.select(_db.decks)
          ..where((t) => t.name.equals(name) & t.id.equals(deckId).not()))
        .getSingleOrNull();
    if (dupe != null) {
      throw ApiFailure(409, 'A deck named "$name" already exists',
          field: 'name');
    }
    await (_db.update(_db.decks)..where((t) => t.id.equals(deckId)))
        .write(db.DecksCompanion(name: Value(name)));
    return Deck(id: deckId, name: name, createdAt: row.createdAt);
  }

  @override
  Future<void> deleteDeck(int deckId) async {
    final row = await (_db.select(_db.decks)
          ..where((t) => t.id.equals(deckId)))
        .getSingleOrNull();
    if (row == null) {
      throw ApiFailure(404, 'Deck $deckId not found', field: 'deckId');
    }
    await _db.transaction(() async {
      final cardIds = await (_db.selectOnly(_db.cards)
            ..addColumns([_db.cards.id])
            ..where(_db.cards.deckId.equals(deckId)))
          .map((r) => r.read(_db.cards.id)!)
          .get();
      if (cardIds.isNotEmpty) {
        await (_db.delete(_db.reviewLog)
              ..where((t) => t.cardId.isIn(cardIds)))
            .go();
      }
      final noteIds = await (_db.selectOnly(_db.notes)
            ..addColumns([_db.notes.id])
            ..where(_db.notes.deckId.equals(deckId)))
          .map((r) => r.read(_db.notes.id)!)
          .get();
      if (noteIds.isNotEmpty) {
        await (_db.delete(_db.noteTags)
              ..where((t) => t.noteId.isIn(noteIds)))
            .go();
      }
      await (_db.delete(_db.cards)
            ..where((t) => t.deckId.equals(deckId)))
          .go();
      await (_db.delete(_db.notes)
            ..where((t) => t.deckId.equals(deckId)))
          .go();
      await (_db.delete(_db.decks)..where((t) => t.id.equals(deckId))).go();
    });
  }

  @override
  Future<Note> createNote(int deckId, NoteInput input) async {
    // Validate everything before touching the database.
    final v = _validateNoteInput(input);

    return _db.transaction(() async {
      await _requireDeck(deckId);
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

  @override
  Future<Note> updateNote(int noteId, NoteInput input) async {
    final v = _validateNoteInput(input);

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

  @override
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

  @override
  Future<BrowseList> searchNotes(
    String query, {
    String? tag,
    CardFlag? flag,
  }) async {
    // The DSL executes here, behind the contract. Parse failures are
    // client errors: the message carries the position for inline
    // display in the frontend.
    QueryNode? ast;
    try {
      ast = parseQuery(query);
    } on FormatException catch (e) {
      throw ApiFailure(400, e.message);
    }

    final rows = await (_db.select(_db.notes)
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
    final deckRows = await _db.select(_db.decks).get();
    final deckNames = {for (final d in deckRows) d.id: d.name};
    final tags = await _tagsByNoteId({for (final r in rows) r.id});
    final cardStates = await _cardStatesByNoteId({for (final r in rows) r.id});

    // Tag filter: exact tag name, case-insensitive.
    Set<int>? tagNoteIds;
    if (tag != null && tag.trim().isNotEmpty) {
      final tagRow = await (_db.select(_db.tags)
            ..where((t) => t.name.lower().equals(tag.trim().toLowerCase())))
          .getSingleOrNull();
      if (tagRow == null) {
        return const BrowseList(items: [], totalItems: 0);
      }
      final joins = await (_db.select(_db.noteTags)
            ..where((t) => t.tagId.equals(tagRow.id)))
          .get();
      tagNoteIds = {for (final j in joins) j.noteId};
    }

    final items = <BrowseNote>[];
    for (final r in rows) {
      if (tagNoteIds != null && !tagNoteIds.contains(r.id)) continue;
      final note = toNote(r, tags: tags[r.id] ?? '');
      final deckName = deckNames[note.deckId] ?? '';
      final state = cardStates[note.id];
      if (state == null) continue; // 1:1 rule — every note has a card
      if (flag != null && state.flag != flag) continue;
      final browseNote = BrowseNote(
        note: note,
        deckName: deckName,
        cardId: state.cardId,
        suspended: state.suspended,
        flag: state.flag,
        reps: state.reps,
        lapses: state.lapses,
        due: state.due,
      );
      // DSL evaluation happens in the backend, never in the frontend.
      if (!evaluateQuery(ast, browseNote)) continue;
      items.add(browseNote);
    }
    return BrowseList(items: items, totalItems: items.length);
  }

  @override
  Future<TagList> listTags() async {
    final tagRows = await (_db.select(_db.tags)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    final joinRows = await _db.select(_db.noteTags).get();
    final counts = <int, int>{};
    for (final j in joinRows) {
      counts.update(j.tagId, (c) => c + 1, ifAbsent: () => 1);
    }
    final items = [
      for (final t in tagRows)
        TagInfo(id: t.id, name: t.name, noteCount: counts[t.id] ?? 0),
    ];
    return TagList(items: items, totalItems: items.length);
  }

  @override
  Future<TagInfo> renameTag(int tagId, String newName) async {
    final name = newName.trim();
    if (name.isEmpty) {
      throw const ApiFailure(400, 'Tag name is required', field: 'name');
    }
    if (name.length > NoteRules.tagNameMaxLength) {
      throw ApiFailure(
        400,
        'Tag names must be at most ${NoteRules.tagNameMaxLength} characters',
        field: 'name',
      );
    }
    final row = await (_db.select(_db.tags)..where((t) => t.id.equals(tagId)))
        .getSingleOrNull();
    if (row == null) {
      throw ApiFailure(404, 'Tag $tagId not found', field: 'tagId');
    }
    final conflict = await (_db.select(_db.tags)
          ..where((t) => t.name.lower().equals(name.toLowerCase()) &
              t.id.equals(tagId).not()))
        .getSingleOrNull();
    if (conflict != null) {
      throw ApiFailure(409, 'A tag named "$name" already exists',
          field: 'name');
    }
    await (_db.update(_db.tags)..where((t) => t.id.equals(tagId)))
        .write(db.TagsCompanion(name: Value(name)));
    final joins = await (_db.select(_db.noteTags)
          ..where((t) => t.tagId.equals(tagId)))
        .get();
    return TagInfo(id: tagId, name: name, noteCount: joins.length);
  }

  @override
  Future<TagInfo> createTag(String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty) {
      throw const ApiFailure(400, 'Tag name is required', field: 'name');
    }
    if (name.length > NoteRules.tagNameMaxLength) {
      throw ApiFailure(
        400,
        'Tag names must be at most ${NoteRules.tagNameMaxLength} characters',
        field: 'name',
      );
    }
    final conflict = await (_db.select(_db.tags)
          ..where((t) => t.name.lower().equals(name.toLowerCase())))
        .getSingleOrNull();
    if (conflict != null) {
      throw ApiFailure(409, 'A tag named "$name" already exists',
          field: 'name');
    }
    try {
      final id = await _db.into(_db.tags).insert(
            db.TagsCompanion.insert(name: name),
          );
      return TagInfo(id: id, name: name, noteCount: 0);
    } on Object catch (e) {
      // Race-safe: the unique index is the final arbiter.
      if (_isUniqueViolation(e)) {
        throw ApiFailure(409, 'A tag named "$name" already exists',
            field: 'name');
      }
      rethrow;
    }
  }

  @override
  Future<void> deleteTag(int tagId) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.tags)
            ..where((t) => t.id.equals(tagId)))
          .getSingleOrNull();
      if (row == null) {
        throw ApiFailure(404, 'Tag $tagId not found', field: 'tagId');
      }
      await (_db.delete(_db.noteTags)
            ..where((t) => t.tagId.equals(tagId)))
          .go();
      await (_db.delete(_db.tags)..where((t) => t.id.equals(tagId))).go();
    });
  }

  @override
  Future<void> mergeTags(int sourceTagId, int targetTagId) async {
    if (sourceTagId == targetTagId) return;
    await _db.transaction(() async {
      final source = await (_db.select(_db.tags)
            ..where((t) => t.id.equals(sourceTagId)))
          .getSingleOrNull();
      final target = await (_db.select(_db.tags)
            ..where((t) => t.id.equals(targetTagId)))
          .getSingleOrNull();
      if (source == null) {
        throw ApiFailure(404, 'Tag $sourceTagId not found', field: 'tagId');
      }
      if (target == null) {
        throw ApiFailure(404, 'Tag $targetTagId not found', field: 'tagId');
      }
      // Move every join to the target (INSERT OR IGNORE dedupes notes
      // that already carry the target tag), then delete the source.
      final joins = await (_db.select(_db.noteTags)
            ..where((t) => t.tagId.equals(sourceTagId)))
          .get();
      for (final j in joins) {
        await _db.into(_db.noteTags).insert(
              db.NoteTagsCompanion.insert(
                noteId: j.noteId,
                tagId: targetTagId,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      await (_db.delete(_db.noteTags)
            ..where((t) => t.tagId.equals(sourceTagId)))
          .go();
      await (_db.delete(_db.tags)..where((t) => t.id.equals(sourceTagId)))
          .go();
    });
  }

  @override
  Future<int> deleteUnusedTags() async {
    return _db.transaction(() async {
      final joinRows = await _db.select(_db.noteTags).get();
      final used = {for (final j in joinRows) j.tagId};
      final all = await _db.select(_db.tags).get();
      var deleted = 0;
      for (final t in all) {
        if (!used.contains(t.id)) {
          await (_db.delete(_db.tags)..where((x) => x.id.equals(t.id))).go();
          deleted++;
        }
      }
      return deleted;
    });
  }

  @override
  Future<void> setCardSuspended(int cardId, bool suspended) async {
    final updated = await (_db.update(_db.cards)
          ..where((t) => t.id.equals(cardId)))
        .write(db.CardsCompanion(suspended: Value(suspended)));
    if (updated == 0) {
      throw ApiFailure(404, 'Card $cardId not found', field: 'cardId');
    }
  }

  @override
  Future<void> setCardFlag(int cardId, CardFlag flag) async {
    final updated = await (_db.update(_db.cards)
          ..where((t) => t.id.equals(cardId)))
        .write(db.CardsCompanion(flag: Value(flag.storageName)));
    if (updated == 0) {
      throw ApiFailure(404, 'Card $cardId not found', field: 'cardId');
    }
  }

  @override
  Future<StudyList> listDueCards(int deckId) async {
    await _requireDeck(deckId);
    final now = DateTime.now().toUtc();
    final cardRows = await (_db.select(_db.cards)
          ..where((t) =>
              t.deckId.equals(deckId) &
              t.due.isSmallerOrEqualValue(now) &
              // Suspended cards and leeches never appear in the due list.
              t.suspended.equals(false) &
              t.lapses.isSmallerThanValue(CardRules.leechLimit))
          ..orderBy([
            (t) => OrderingTerm.asc(t.due),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    final noteRows = await (_db.select(_db.notes)
          ..where((t) => t.id.isIn(cardRows.map((c) => c.noteId))))
        .get();
    final notesById = {for (final n in noteRows) n.id: n};
    final tags = await _tagsByNoteId({for (final n in noteRows) n.id});
    final items = [
      for (final c in cardRows)
        StudyCard(
          card: toCard(c),
          note: toNote(
            notesById[c.noteId]!,
            tags: tags[c.noteId] ?? '',
          ),
        ),
    ];

    // The earliest scheduled review after now — surfaced so study
    // screens can tell the user when the next card comes due.
    final nextDueExp = _db.cards.due.min();
    final nextQuery = _db.selectOnly(_db.cards)..addColumns([nextDueExp]);
    nextQuery.where(
      _db.cards.deckId.equals(deckId) &
          _db.cards.due.isBiggerThanValue(now) &
          _db.cards.suspended.equals(false) &
          _db.cards.lapses.isSmallerThanValue(CardRules.leechLimit),
    );
    final nextDue = (await nextQuery.getSingle()).read(nextDueExp);

    return StudyList(
      items: items,
      totalItems: items.length,
      nextDueAt: nextDue,
    );
  }

  @override
  Future<ReviewResult> reviewCard(int cardId, ReviewGrade grade) async {
    await _ensureWeightsLoaded();
    final row = await (_db.select(_db.cards)
          ..where((t) => t.id.equals(cardId)))
        .getSingleOrNull();
    if (row == null) {
      throw ApiFailure(404, 'Card $cardId not found', field: 'cardId');
    }
    if (row.suspended) {
      throw ApiFailure(409, 'Card $cardId is suspended', field: 'cardId');
    }

    final now = DateTime.now().toUtc();
    final before = toCard(row);

    // The pure scheduling rule lives in the domain; this method only
    // loads, delegates and persists.
    final result = _scheduler.review(before, grade, now);
    final updated = result.card;
    await (_db.update(_db.cards)..where((t) => t.id.equals(cardId))).write(
      db.CardsCompanion(
        stability: Value(updated.stability),
        difficulty: Value(updated.difficulty),
        stabilityFast: Value(updated.stabilityFast),
        due: Value(updated.due),
        reps: Value(updated.reps),
        lapses: Value(updated.lapses),
        lastReview: Value(updated.lastReview),
      ),
    );

    // Review history — the training data for FSRS optimization (v6).
    await _db.into(_db.reviewLog).insert(
          db.ReviewLogCompanion.insert(
            cardId: cardId,
            rating: grade.fsrsRating,
            reviewedAt: now,
            elapsedDays: elapsedDays(before, now),
            repsBefore: before.reps,
          ),
        );

    return result;
  }

  @override
  Future<int> getReviewCount() async {
    final countExp = _db.reviewLog.id.count();
    final query = _db.selectOnly(_db.reviewLog)..addColumns([countExp]);
    return (await query.getSingle()).read(countExp) ?? 0;
  }

  @override
  Future<List<double>> getFsrsWeights() async {
    final stored = await _readStoredWeights();
    return stored ?? List.of(fsrs7DefaultParameters);
  }

  @override
  Future<OptimizationResult> optimizeFsrs() async {
    final rows = await (_db.select(_db.reviewLog)
          ..orderBy([(t) => OrderingTerm.asc(t.reviewedAt)]))
        .get();
    if (rows.length < fsrsOptimizationMinReviews) {
      throw ApiFailure(
        409,
        'Need $fsrsOptimizationMinReviews reviews to optimize '
        '(have ${rows.length})',
        field: 'reviews',
      );
    }
    final records = [
      for (final r in rows)
        ReviewRecord(
          cardId: r.cardId,
          rating: r.rating,
          elapsedDays: r.elapsedDays,
          repsBefore: r.repsBefore,
          reviewedAtMs: r.reviewedAt.millisecondsSinceEpoch,
        ),
    ];
    final initial = await getFsrsWeights();

    // The optimizer is pure Dart — run it in a background isolate so
    // the UI isolate stays responsive for the whole training run.
    final run = await Isolate.run(
      () => FsrsOptimizer.optimize(records, initialWeights: initial),
    );

    await _db.into(_db.appSettings).insert(
          db.AppSettingsCompanion.insert(
            key: _fsrsWeightsKey,
            value: jsonEncode(run.weights),
          ),
          mode: InsertMode.insertOrReplace,
        );
    final result = OptimizationResult(
      lossBefore: run.lossBefore,
      lossAfter: run.lossAfter,
      iterations: run.iterations,
      reviewCount: run.reviewCount,
      weights: run.weights,
    );
    await _db.into(_db.appSettings).insert(
          db.AppSettingsCompanion.insert(
            key: _fsrsLastResultKey,
            value: jsonEncode({
              'lossBefore': run.lossBefore,
              'lossAfter': run.lossAfter,
              'iterations': run.iterations,
              'reviewCount': run.reviewCount,
            }),
          ),
          mode: InsertMode.insertOrReplace,
        );

    // New weights take effect immediately.
    _scheduler = Scheduler(fsrs: Fsrs(run.weights), random: math.Random());
    _weightsLoaded = true;
    return result;
  }

  @override
  Future<GlyphExport> exportData() async {
    final deckRows = await (_db.select(_db.decks)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final noteRows = await (_db.select(_db.notes)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final cardRows = await (_db.select(_db.cards)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final tags = await _tagsByNoteId({for (final r in noteRows) r.id});
    final stored = await _readStoredWeights();
    return GlyphExport(
      decks: [
        for (final r in deckRows)
          Deck(id: r.id, name: r.name, createdAt: r.createdAt),
      ],
      notes: [for (final r in noteRows) toNote(r, tags: tags[r.id] ?? '')],
      cards: [for (final r in cardRows) toCard(r)],
      reviewCount: await getReviewCount(),
      fsrsWeights: stored ?? List.of(fsrs7DefaultParameters),
      fsrsOptimized: stored != null,
    );
  }

  @override
  Future<void> close() => _db.close();

  // ---- internals -------------------------------------------------------

  /// Validates and normalizes every field of [input]. Shared by
  /// [createNote] and [updateNote] so both paths enforce identical
  /// rules. Throws [ApiFailure] (400) with the field name on refusal.
  ({
    String question,
    String option1,
    String option2,
    String option3,
    String option4,
    int answer,
    String explanation,
    String tags,
  }) _validateNoteInput(NoteInput input) {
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

  Future<void> _requireDeck(int deckId) async {
    final row = await (_db.select(_db.decks)
          ..where((t) => t.id.equals(deckId)))
        .getSingleOrNull();
    if (row == null) {
      throw ApiFailure(404, 'Deck $deckId not found', field: 'deckId');
    }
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

  /// Tags for the given note ids as comma-separated strings keyed by
  /// note id — reconstructed from the normalized tables (v6).
  Future<Map<int, String>> _tagsByNoteId(Set<int> noteIds) async {
    if (noteIds.isEmpty) return {};
    final rows = await (_db.select(_db.noteTags).join([
      innerJoin(_db.tags, _db.tags.id.equalsExp(_db.noteTags.tagId)),
    ])..where(_db.noteTags.noteId.isIn(noteIds.toList())))
        .get();
    final names = <int, List<String>>{};
    for (final row in rows) {
      final join = row.readTable(_db.noteTags);
      final tag = row.readTable(_db.tags);
      names.putIfAbsent(join.noteId, () => []).add(tag.name);
    }
    return {for (final e in names.entries) e.key: e.value.join(',')};
  }

  /// Card user state (id, suspended, flag) keyed by note id — the 1:1
  /// generation rule makes note id the natural lookup key.
  Future<Map<int, _CardState>> _cardStatesByNoteId(Set<int> noteIds) async {
    if (noteIds.isEmpty) return {};
    final rows = await (_db.select(_db.cards)
          ..where((t) => t.noteId.isIn(noteIds.toList())))
        .get();
    return {
      for (final r in rows)
        r.noteId: _CardState(
          cardId: r.id,
          suspended: r.suspended,
          flag: CardFlag.fromStorage(r.flag),
          reps: r.reps,
          lapses: r.lapses,
          due: r.due,
        ),
    };
  }

  bool _isUniqueViolation(Object e) {
    final msg = e.toString().toLowerCase();
    return msg.contains('unique') || msg.contains('constraint');
  }
}

/// Card user state for browse rows.
class _CardState {
  const _CardState({
    required this.cardId,
    required this.suspended,
    required this.flag,
    required this.reps,
    required this.lapses,
    required this.due,
  });

  final int cardId;
  final bool suspended;
  final CardFlag flag;
  final int reps;
  final int lapses;
  final DateTime due;
}
