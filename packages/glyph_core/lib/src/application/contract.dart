/// Wire types of the Glyph contract. Clients render these verbatim;
/// they own no rule. Bounds and defaults are runtime data ([Limits]),
/// never mirrored in client code.
library;

import '../domain/card.dart';
import '../domain/deck.dart';
import '../domain/note.dart';

/// Total reviews required before FSRS optimization unlocks. Served to
/// clients through [Limits.fsrsOptimizationMinReviews].
const int fsrsOptimizationMinReviews = 10000;
/// Runtime limits and defaults, served by the backend.
/// Clients read these instead of hard-coding caps.
class Limits {
  const Limits({
    required this.deckNameMaxLength,
    required this.noteFieldMaxLength,
    required this.noteTagsMaxLength,
    required this.answerOptionCount,
    required this.desiredRetention,
    required this.minIntervalDays,
    required this.leechLimit,
    this.fsrsOptimizationMinReviews = 10000,
  });

  /// Maximum deck name length, from [DeckRules.nameMaxLength].
  final int deckNameMaxLength;

  /// Maximum question / option / explanation length,
  /// from [NoteRules.textFieldMaxLength].
  final int noteFieldMaxLength;

  /// Maximum tags string length, from [NoteRules.tagsMaxLength].
  final int noteTagsMaxLength;

  /// Number of options per note; valid answers are 1..answerOptionCount.
  final int answerOptionCount;

  /// Desired retention FSRS schedules for, from
  /// [CardRules.desiredRetention].
  final double desiredRetention;

  /// Minimum scheduled interval in days, from
  /// [CardRules.minIntervalDays].
  final int minIntervalDays;

  /// Lapse count at which a card is suspended (leech), from
  /// [CardRules.leechLimit]. Suspended cards leave the due list.
  final int leechLimit;

  /// Total reviews required before FSRS optimization unlocks. Served
  /// as runtime data so clients never hard-code the gate.
  final int fsrsOptimizationMinReviews;
}

/// A deck together with its live card counts, computed by the backend
/// at read time. [totalCount] is every card in the deck; [newCount] is
/// cards never reviewed (reps == 0); [dueCount] is reviewed cards whose
/// due time has passed. New and due are disjoint — a new card is due
/// immediately but counts as new, Anki-style. [learnedCount] is cards
/// in the FSRS review (graduated) phase — reviewed cards still in
/// (re)learning do not count as learned.
class DeckSummary {
  const DeckSummary({
    required this.deck,
    required this.totalCount,
    required this.newCount,
    required this.dueCount,
    required this.learnedCount,
  });

  final Deck deck;
  final int totalCount;
  final int newCount;
  final int dueCount;
  final int learnedCount;
}

/// Envelope for deck list responses. [totalItems] is the authoritative
/// total — clients never derive it from `items.length`.
class DeckList {
  const DeckList({required this.items, required this.totalItems});

  final List<DeckSummary> items;
  final int totalItems;
}

/// Envelope for note list responses.
class NoteList {
  const NoteList({required this.items, required this.totalItems});

  final List<Note> items;
  final int totalItems;
}

/// A note together with the name of the deck it belongs to and its
/// card's user state — everything the browse screen needs to render a
/// result row, a preview, and the suspend/flag controls.
class BrowseNote {
  const BrowseNote({
    required this.note,
    required this.deckName,
    required this.cardId,
    required this.suspended,
    required this.flag,
    required this.reps,
    required this.lapses,
    required this.due,
  });

  final Note note;
  final String deckName;
  final int cardId;
  final bool suspended;
  final CardFlag flag;

  /// Total reviews — 0 means the card is new (never reviewed).
  final int reps;

  /// Reviews graded Fail; at [CardRules.leechLimit] the card is a leech.
  final int lapses;

  /// When the card becomes due (UTC). New cards are due at creation.
  final DateTime due;
}

/// Envelope for note search responses. [totalItems] is the authoritative
/// total — clients never derive it from `items.length`.
class BrowseList {
  const BrowseList({required this.items, required this.totalItems});

  final List<BrowseNote> items;
  final int totalItems;
}

/// A tag with its usage count — served for autocomplete and management.
class TagInfo {
  const TagInfo({
    required this.id,
    required this.name,
    required this.noteCount,
  });

  final int id;
  final String name;
  final int noteCount;
}

/// Envelope for tag list responses.
class TagList {
  const TagList({required this.items, required this.totalItems});

  final List<TagInfo> items;
  final int totalItems;
}

/// A due card together with the note it was generated from — everything
/// a study screen needs to render one prompt.
class StudyCard {
  const StudyCard({required this.card, required this.note});

  final Card card;
  final Note note;
}

/// Envelope for due-card list responses. [nextDueAt] is the earliest
/// scheduled review after now (null when no card is scheduled ahead) —
/// shown by study screens in their all-caught-up state.
class StudyList {
  const StudyList({
    required this.items,
    required this.totalItems,
    required this.nextDueAt,
  });

  final List<StudyCard> items;
  final int totalItems;
  final DateTime? nextDueAt;
}

/// The strict note shape a client sends to create a note.
/// Field names mirror the schema: question, option_1..4, answer,
/// explanation, tags.
class NoteInput {
  const NoteInput({
    required this.question,
    required this.option1,
    required this.option2,
    required this.option3,
    required this.option4,
    required this.answer,
    required this.explanation,
    required this.tags,
  });

  final String question;
  final String option1;
  final String option2;
  final String option3;
  final String option4;

  /// Which option is correct: 1–[Limits.answerOptionCount].
  final int answer;

  /// Optional; may be empty.
  final String explanation;

  /// Optional comma-separated tags; may be empty.
  final String tags;
}

/// The result of an FSRS optimization run, logged for display in
/// settings: the loss trace, the iteration count, and the trained
/// weights now active for scheduling.
class OptimizationResult {
  const OptimizationResult({
    required this.lossBefore,
    required this.lossAfter,
    required this.iterations,
    required this.reviewCount,
    required this.weights,
  });

  final double lossBefore;
  final double lossAfter;
  final int iterations;

  /// Total review events the run trained on.
  final int reviewCount;

  /// The 34 trained FSRS-7 weights, now stored and in use.
  final List<double> weights;
}

/// Expanded per-deck statistics for the deck info screen, computed by
/// the backend at read time. Phase counts classify every card with
/// [classifyCardPhase]; [dueTodayCount] is reviewed, active cards whose
/// due time has passed — disjoint from [newCount], Anki-style, like
/// [DeckSummary]. Averages are null until at least one card has been
/// reviewed; [retentionRate] is the Pass share of the last 30 days of
/// reviews, null when there are none.
class DeckStatsDetail {
  const DeckStatsDetail({
    required this.totalNotes,
    required this.totalCards,
    required this.newCount,
    required this.learningCount,
    required this.reviewCount,
    required this.relearningCount,
    required this.dueTodayCount,
    required this.nextDueAt,
    required this.avgStability,
    required this.avgDifficulty,
    required this.avgRetrievability,
    required this.reviewsLast7Days,
    required this.reviewsLast30Days,
    required this.retentionRate,
    required this.suspendedCount,
    required this.leechCount,
    required this.flagCounts,
  });

  final int totalNotes;
  final int totalCards;

  /// FSRS phase breakdown — every card falls in exactly one phase.
  final int newCount;
  final int learningCount;
  final int reviewCount;
  final int relearningCount;

  /// Reviewed, non-suspended, non-leech cards due right now.
  final int dueTodayCount;

  /// The earliest scheduled review after now among active cards; null
  /// when nothing is scheduled ahead.
  final DateTime? nextDueAt;

  /// Means over reviewed cards. FSRS has no SM-2-style ease factor;
  /// [avgRetrievability] is its equivalent — the mean current recall
  /// probability, computed with the active FSRS weights.
  final double? avgStability;
  final double? avgDifficulty;
  final double? avgRetrievability;

  /// Review-log activity for this deck's cards.
  final int reviewsLast7Days;
  final int reviewsLast30Days;

  /// Pass share of the last 30 days of reviews (0..1); null when the
  /// window has no reviews.
  final double? retentionRate;

  /// User-suspended cards, and leeches (lapses >= the leech limit)
  /// separately — leeches leave the due list without the user flag.
  final int suspendedCount;
  final int leechCount;

  /// Cards per flag; every [CardFlag] value is present (none included).
  final Map<CardFlag, int> flagCounts;
}

/// A full data export — everything needed to back up or reconstruct a
/// library: decks, notes (with their tag strings), cards (with their
/// FSRS schedule and user state), the review count, and the active
/// FSRS weights. Produced by [GlyphBackend.exportData]; consumed by
/// the headless CLI's `export` command.
class GlyphExport {
  const GlyphExport({
    required this.decks,
    required this.notes,
    required this.cards,
    required this.reviewCount,
    required this.fsrsWeights,
    required this.fsrsOptimized,
  });

  final List<Deck> decks;
  final List<Note> notes;
  final List<Card> cards;
  final int reviewCount;
  final List<double> fsrsWeights;

  /// Whether the weights are optimized (stored) rather than defaults.
  final bool fsrsOptimized;
}
