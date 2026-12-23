/// Contract enforcement at the backend boundary.
///
/// The [GlyphBackend] contract promises clients exactly two outcomes
/// per call: a result, or an [ApiFailure]. The raw Drift
/// implementation can also throw unwrapped exceptions (SqliteException,
/// StateError, ...), which would leak infrastructure details across
/// the boundary and bypass every client's `on ApiFailure` handling.
///
/// [ContractGuardBackend] delegates to an inner [GlyphBackend] and
/// converts any non-[ApiFailure] error into a 500 [ApiFailure] whose
/// [ApiFailure.cause] carries the original error for debugging. Both
/// openers in [open_backend.dart] wrap their backend in this guard, so
/// every client — Flutter app, headless CLI, tests — receives the
/// strict contract, present and future methods alike.
library;

import '../application/api_failure.dart';
import '../application/contract.dart';
import '../application/facade.dart';
import '../domain/card.dart';
import '../domain/deck.dart';
import '../domain/note.dart';

/// A [GlyphBackend] decorator that enforces the contract's error
/// boundary: results and [ApiFailure]s pass through untouched; any
/// other exception becomes a 500 [ApiFailure].
class ContractGuardBackend implements GlyphBackend {
  const ContractGuardBackend(this._inner);

  final GlyphBackend _inner;

  /// Runs [call], translating any non-[ApiFailure] error into a 500
  /// [ApiFailure]. The message stays generic on purpose — raw
  /// infrastructure errors are never safe to show in the UI; the
  /// original travels in [ApiFailure.cause] for logs.
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiFailure {
      rethrow;
    } on Object catch (e) {
      throw ApiFailure(
        500,
        'Internal backend error. Please try again.',
        cause: e,
      );
    }
  }

  @override
  Limits get limits => _inner.limits;

  @override
  Future<Deck> createDeck(String name) =>
      _guard(() => _inner.createDeck(name));

  @override
  Future<Deck> renameDeck(int deckId, String name) =>
      _guard(() => _inner.renameDeck(deckId, name));

  @override
  Future<void> deleteDeck(int deckId) =>
      _guard(() => _inner.deleteDeck(deckId));

  @override
  Future<DeckList> listDecks() => _guard(() => _inner.listDecks());

  @override
  Future<DeckDetail> getDeck(int deckId) =>
      _guard(() => _inner.getDeck(deckId));

  @override
  Future<DeckStatsDetail> getDeckStats(int deckId) =>
      _guard(() => _inner.getDeckStats(deckId));

  @override
  Future<NoteList> listNotes(int deckId) =>
      _guard(() => _inner.listNotes(deckId));

  @override
  Future<Note> createNote(int deckId, NoteInput input) =>
      _guard(() => _inner.createNote(deckId, input));

  @override
  Future<BrowseList> searchNotes(
    String query, {
    String? tag,
    CardFlag? flag,
  }) =>
      _guard(() => _inner.searchNotes(query, tag: tag, flag: flag));

  @override
  Future<TagList> listTags() => _guard(() => _inner.listTags());

  @override
  Future<TagInfo> renameTag(int tagId, String newName) =>
      _guard(() => _inner.renameTag(tagId, newName));

  @override
  Future<void> mergeTags(int sourceTagId, int targetTagId) =>
      _guard(() => _inner.mergeTags(sourceTagId, targetTagId));

  @override
  Future<int> deleteUnusedTags() => _guard(() => _inner.deleteUnusedTags());

  @override
  Future<TagInfo> createTag(String name) =>
      _guard(() => _inner.createTag(name));

  @override
  Future<void> deleteTag(int tagId) =>
      _guard(() => _inner.deleteTag(tagId));

  @override
  Future<void> setCardSuspended(int cardId, bool suspended) =>
      _guard(() => _inner.setCardSuspended(cardId, suspended));

  @override
  Future<void> setCardFlag(int cardId, CardFlag flag) =>
      _guard(() => _inner.setCardFlag(cardId, flag));

  @override
  Future<Note> updateNote(int noteId, NoteInput input) =>
      _guard(() => _inner.updateNote(noteId, input));

  @override
  Future<void> deleteNote(int noteId) =>
      _guard(() => _inner.deleteNote(noteId));

  @override
  Future<StudyList> listDueCards(int deckId) =>
      _guard(() => _inner.listDueCards(deckId));

  @override
  Future<ReviewResult> reviewCard(int cardId, ReviewGrade grade) =>
      _guard(() => _inner.reviewCard(cardId, grade));

  @override
  Future<int> getReviewCount() => _guard(() => _inner.getReviewCount());

  @override
  Future<List<double>> getFsrsWeights() =>
      _guard(() => _inner.getFsrsWeights());

  @override
  Future<OptimizationResult> optimizeFsrs() =>
      _guard(() => _inner.optimizeFsrs());

  @override
  Future<GlyphExport> exportData() => _guard(() => _inner.exportData());

  @override
  Future<void> close() => _guard(() => _inner.close());
}
