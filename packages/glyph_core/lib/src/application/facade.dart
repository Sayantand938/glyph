/// The strict contract the Glyph backend provides.
///
/// This abstract interface is the ONLY backend surface clients import.
/// Swapping the backend (Drift today, anything tomorrow) means swapping
/// the implementation behind this contract — clients never change.
library;

import '../domain/card.dart';
import '../domain/deck.dart';
import '../domain/note.dart';
import 'contract.dart';

abstract interface class GlyphBackend {
  /// Runtime limits and defaults. Read these; never mirror them.
  Limits get limits;

  /// Creates a deck with [name] (normalized by the backend).
  ///
  /// Throws [ApiFailure] on refusal (blank name, over the length cap).
  Future<Deck> createDeck(String name);

  /// Renames a deck. The new name is normalized and validated exactly
  /// like [createDeck].
  ///
  /// Throws [ApiFailure] (404) for an unknown deck, (409) when the name
  /// is taken by another deck, (400) on invalid input.
  Future<Deck> renameDeck(int deckId, String name);

  /// Deletes a deck together with its notes, cards, tag links, and
  /// review history. The tags themselves survive —
  /// [deleteUnusedTags] cleans up any that become orphaned.
  ///
  /// Throws [ApiFailure] (404) for an unknown deck.
  Future<void> deleteDeck(int deckId);

  /// Lists all decks, oldest first, in a [DeckList] envelope.
  Future<DeckList> listDecks();

  /// Returns a deck with its live note/card counts.
  ///
  /// Throws [ApiFailure] (404) when the deck does not exist.
  Future<DeckDetail> getDeck(int deckId);

  /// The expanded statistics of a deck — phase breakdown, due and
  /// scheduled counts, FSRS averages, review-log activity, retention,
  /// suspension and flag distribution — computed at read time.
  ///
  /// Throws [ApiFailure] (404) when the deck does not exist.
  Future<DeckStatsDetail> getDeckStats(int deckId);

  /// Lists the notes of a deck, oldest first, in a [NoteList] envelope.
  Future<NoteList> listNotes(int deckId);

  /// Creates a note in [deckId] from the strict [NoteInput] schema and
  /// generates its card — 1:1 for now — in one transaction. The
  /// generation rule belongs to the backend.
  ///
  /// Throws [ApiFailure] (404) for an unknown deck, and (400) with
  /// field `question` / `option_1`..`option_4` / `answer` /
  /// `explanation` / `tags` on invalid input.
  Future<Note> createNote(int deckId, NoteInput input);

  /// Searches all notes across all decks, oldest first, executing the
  /// Glyph search DSL (see `application/search/query_parser.dart`):
  /// free text, `tag:` / `deck:` / `flag:` / `is:` filters, AND / OR /
  /// NOT and parentheses. A blank query returns every note. Free text
  /// matches the question, options, explanation, tags and deck name.
  ///
  /// The query language executes HERE, behind the contract — frontends
  /// send the query string and never filter datasets themselves.
  /// Filtering runs in the backend process over the fetched rows; SQL
  /// pushdown is a backend-internal optimization that must not change
  /// these semantics.
  ///
  /// Throws [ApiFailure] (400) when the query fails to parse — the
  /// message carries the position of the problem for inline display.
  ///
  /// [tag] and [flag] are convenience filters ANDed with the query
  /// (both are also expressible as `tag:` / `flag:` DSL fields).
  Future<BrowseList> searchNotes(
    String query, {
    String? tag,
    CardFlag? flag,
  });

  /// Lists all tags with their note counts, alphabetically — for
  /// autocomplete and tag management.
  Future<TagList> listTags();

  /// Renames a tag. The new name is normalized like any tag input.
  ///
  /// Throws [ApiFailure] (404) for an unknown tag, (409) when the name
  /// is taken, (400) on invalid input.
  Future<TagInfo> renameTag(int tagId, String newName);

  /// Merges [sourceTagId] into [targetTagId]: every note carrying the
  /// source tag gets the target tag instead, then the source tag is
  /// deleted. No-op when both ids are equal.
  ///
  /// Throws [ApiFailure] (404) for an unknown tag.
  Future<void> mergeTags(int sourceTagId, int targetTagId);

  /// Deletes every tag no note references. Returns the number deleted.
  Future<int> deleteUnusedTags();

  /// Creates a standalone tag with [name], normalized like any tag
  /// input (trimmed; at most NoteRules.tagNameMaxLength characters).
  /// Returns the new tag with noteCount 0.
  /// Throws [ApiFailure] (400) on invalid input, (409) when the name
  /// is taken by another tag (case-insensitive).
  Future<TagInfo> createTag(String name);

  /// Deletes a tag and removes it from every note carrying it — the
  /// note_tags links go too; the notes themselves are untouched.
  /// Throws [ApiFailure] (404) for an unknown tag.
  Future<void> deleteTag(int tagId);

  /// Suspends or unsuspends a card. Suspended cards are excluded from
  /// due calculations and the study queue.
  ///
  /// Throws [ApiFailure] (404) for an unknown card.
  Future<void> setCardSuspended(int cardId, bool suspended);

  /// Assigns a card's flag.
  ///
  /// Throws [ApiFailure] (404) for an unknown card.
  Future<void> setCardFlag(int cardId, CardFlag flag);

  /// Replaces the editable fields of note [noteId] with [input],
  /// validated exactly like [createNote]. The generated card keeps its
  /// FSRS schedule — editing content never resets review progress.
  ///
  /// Throws [ApiFailure] (404) for an unknown note, and (400) with
  /// field `question` / `option_1`..`option_4` / `answer` /
  /// `explanation` / `tags` on invalid input.
  Future<Note> updateNote(int noteId, NoteInput input);

  /// Deletes a note together with its generated card, tag links, and
  /// review history. The tags themselves survive — [deleteUnusedTags]
  /// cleans up any that become orphaned.
  ///
  /// Throws [ApiFailure] (404) for an unknown note.
  Future<void> deleteNote(int noteId);

  /// Lists the cards due for review in [deckId] right now — new cards
  /// and cards whose due time has passed — oldest due first, each with
  /// its note. The study session is a snapshot: grading never
  /// re-queues a card within the same session. Leeches (cards with
  /// [Limits.leechLimit] or more lapses) are suspended and excluded.
  ///
  /// Throws [ApiFailure] (404) for an unknown deck.
  Future<StudyList> listDueCards(int deckId);

  /// Grades [cardId] [grade] and reschedules it with FSRS-7. Pass maps
  /// to FSRS Good, Fail to FSRS Again; the scheduled interval is
  /// floored at [Limits.minIntervalDays] — no same-day relearning.
  /// Returns the updated card and the interval actually scheduled.
  ///
  /// Throws [ApiFailure] (404) for an unknown card.
  Future<ReviewResult> reviewCard(int cardId, ReviewGrade grade);

  /// The total number of reviews ever logged — the training data size
  /// for FSRS optimization, shown as progress toward
  /// [Limits.fsrsOptimizationMinReviews].
  Future<int> getReviewCount();

  /// The FSRS-7 weights currently used for scheduling — the stored
  /// optimized weights, or the FSRS-7 defaults when never optimized.
  Future<List<double>> getFsrsWeights();

  /// Trains the FSRS-7 weights on the logged review history and
  /// stores them for all future scheduling. Runs in a background
  /// isolate; the returned result carries the loss trace for display.
  ///
  /// Throws [ApiFailure] (409) when fewer than
  /// [Limits.fsrsOptimizationMinReviews] reviews exist.
  Future<OptimizationResult> optimizeFsrs();

  /// Exports the whole library — decks, notes, cards with their
  /// schedule and user state, the review count, and the active FSRS
  /// weights — for backups and the headless CLI.
  Future<GlyphExport> exportData();

  /// Closes the backend and its database.
  Future<void> close();
}
