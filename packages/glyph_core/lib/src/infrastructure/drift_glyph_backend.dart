/// Drift/SQLite implementation of the [GlyphBackend] contract.
///
/// This is the only place SQL lives. All rule enforcement (validation,
/// uniqueness, card generation) happens here — clients never re-implement
/// it. Errors surface as [ApiFailure] with stable codes and field names.
///
/// The implementation is split into focused stores under [stores/]:
/// deck, note, tag, study, search, and FSRS operations each live in
/// their own class. This class is a thin delegation layer that owns
/// the stores and forwards contract methods to them. Shared state
/// (the FSRS scheduler) lives in [SchedulerState]; shared query
/// helpers live in [query_helpers.dart].
library;

import 'package:drift/drift.dart';

import '../application/contract.dart';
import '../application/facade.dart';
import '../domain/card.dart';
import '../domain/deck.dart';
import '../domain/fsrs.dart';
import '../domain/note.dart';
import 'database.dart' as db;
import 'query_helpers.dart';
import 'row_mappers.dart';
import 'scheduler_state.dart';
import 'stores/stores.dart';

/// [GlyphBackend] backed by a Drift database.
///
/// Delegates to focused stores — see [stores/]. The public class
/// shape is identical to the contract; only the internal organization
/// changed.
class DriftGlyphBackend implements GlyphBackend {
  DriftGlyphBackend(this._db) {
    // One shared SchedulerState — all stores that schedule or read
    // FSRS parameters must see the same active weights.
    _schedulerState = SchedulerState(_db);
    _decks = DeckStore(_db, _schedulerState);
    _notes = NoteStore(_db);
    _tags = TagStore(_db);
    _study = StudyStore(_db, _schedulerState);
    _search = SearchStore(_db);
    _fsrs = FsrsStore(_db, _schedulerState);
  }

  final db.GlyphDatabase _db;

  late final SchedulerState _schedulerState;
  late final DeckStore _decks;
  late final NoteStore _notes;
  late final TagStore _tags;
  late final StudyStore _study;
  late final SearchStore _search;
  late final FsrsStore _fsrs;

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

  // ---- decks -----------------------------------------------------------

  @override
  Future<DeckList> listDecks() => _decks.listDecks();

  @override
  Future<DeckDetail> getDeck(int id) => _decks.getDeck(id);

  @override
  Future<DeckStatsDetail> getDeckStats(int deckId) =>
      _decks.getDeckStats(deckId);

  @override
  Future<Deck> createDeck(String rawName) => _decks.createDeck(rawName);

  @override
  Future<Deck> renameDeck(int deckId, String rawName) =>
      _decks.renameDeck(deckId, rawName);

  @override
  Future<void> deleteDeck(int deckId) => _decks.deleteDeck(deckId);

  // ---- notes -----------------------------------------------------------

  @override
  Future<NoteList> listNotes(int deckId) => _notes.listNotes(deckId);

  @override
  Future<Note> createNote(int deckId, NoteInput input) =>
      _notes.createNote(deckId, input);

  @override
  Future<Note> updateNote(int noteId, NoteInput input) =>
      _notes.updateNote(noteId, input);

  @override
  Future<void> deleteNote(int noteId) => _notes.deleteNote(noteId);

  // ---- search ----------------------------------------------------------

  @override
  Future<BrowseList> searchNotes(
    String query, {
    String? tag,
    CardFlag? flag,
  }) =>
      _search.searchNotes(query, tag: tag, flag: flag);

  // ---- tags ------------------------------------------------------------

  @override
  Future<TagList> listTags() => _tags.listTags();

  @override
  Future<TagInfo> createTag(String rawName) => _tags.createTag(rawName);

  @override
  Future<TagInfo> renameTag(int tagId, String newName) =>
      _tags.renameTag(tagId, newName);

  @override
  Future<void> deleteTag(int tagId) => _tags.deleteTag(tagId);

  @override
  Future<void> mergeTags(int sourceTagId, int targetTagId) =>
      _tags.mergeTags(sourceTagId, targetTagId);

  @override
  Future<int> deleteUnusedTags() => _tags.deleteUnusedTags();

  // ---- study -----------------------------------------------------------

  @override
  Future<void> setCardSuspended(int cardId, bool suspended) =>
      _study.setCardSuspended(cardId, suspended);

  @override
  Future<void> setCardFlag(int cardId, CardFlag flag) =>
      _study.setCardFlag(cardId, flag);

  @override
  Future<StudyList> listDueCards(int deckId) => _study.listDueCards(deckId);

  @override
  Future<ReviewResult> reviewCard(int cardId, ReviewGrade grade) =>
      _study.reviewCard(cardId, grade);

  // ---- FSRS ------------------------------------------------------------

  @override
  Future<int> getReviewCount() => _fsrs.getReviewCount();

  @override
  Future<List<double>> getFsrsWeights() => _fsrs.getFsrsWeights();

  @override
  Future<OptimizationResult> optimizeFsrs() => _fsrs.optimizeFsrs();

  // ---- export / lifecycle -----------------------------------------------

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
    final tags = await tagsByNoteId(_db, {for (final r in noteRows) r.id});
    final stored = await _schedulerState.readStoredWeights();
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
}
