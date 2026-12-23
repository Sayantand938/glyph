/// Domain types for cards, grading and scheduling. Pure Dart — no
/// `dart:io`, no Drift.
///
/// A deck holds notes; each note generates cards (1:1 for now — the
/// generation rule is backend-owned). The card is the schedulable
/// unit: it carries the FSRS-7 memory state and the due date.
library;

import 'dart:math' as math;

import 'fsrs.dart';
import 'fuzz.dart';

/// A card generated from a note.
///
/// FSRS-7 memory state lives here: [stability] (long-term, days),
/// [difficulty] (1–10) and [stabilityFast] (short-term trace).
/// A card with [reps] == 0 has never been reviewed — the FSRS "new"
/// state — and is due immediately.
class Card {
  const Card({
    required this.id,
    required this.noteId,
    required this.deckId,
    required this.createdAt,
    required this.stability,
    required this.difficulty,
    required this.stabilityFast,
    required this.due,
    required this.reps,
    required this.lapses,
    required this.lastReview,
    this.suspended = false,
    this.flag = CardFlag.none,
  });

  final int id;
  final int noteId;
  final int deckId;
  final DateTime createdAt;

  final double stability;
  final double difficulty;
  final double stabilityFast;

  /// When the card becomes due (UTC). New cards are due at creation.
  final DateTime due;

  /// Total reviews. 0 means new (never reviewed).
  final int reps;

  /// Reviews graded Fail.
  final int lapses;

  /// When the card was last reviewed; null while new.
  final DateTime? lastReview;

  /// User-suspended cards leave the due list until unsuspended.
  /// Distinct from leech suspension, which is a due-list filter on
  /// [lapses] and leaves this flag untouched.
  final bool suspended;

  /// User-assigned flag for filtering in browse.
  final CardFlag flag;

  bool get isNew => reps == 0;

  /// The FSRS-7 memory state of this card.
  MemoryState get memoryState => MemoryState(
        stability: stability,
        difficulty: difficulty,
        stabilityFast: stabilityFast,
      );
}

/// The two grades Glyph offers. Pass maps to FSRS Good(3), Fail to
/// FSRS Again(1) — no Hard/Easy buttons, no same-day relearning.
enum ReviewGrade {
  pass,
  fail;

  /// The FSRS rating (1–4) this grade maps to.
  int get fsrsRating => this == ReviewGrade.pass ? 3 : 1;
}

/// User-assigned card flags for browse filtering: red, yellow and
/// green (plus none). How they are RENDERED is the client's business
/// (Glyph renders them as monochrome letter badges — its hard rule is
/// no color accents — plus hue swatches on the deck info stats, per
/// the user's comps). Values removed from this set read back as
/// [CardFlag.none] via [fromStorage].
enum CardFlag {
  none,
  red,
  yellow,
  green;

  /// Stable string form for storage.
  String get storageName => name;

  static CardFlag fromStorage(String value) =>
      CardFlag.values.asNameMap()[value] ?? CardFlag.none;
}

/// The outcome of grading a card: the updated card plus the interval
/// actually scheduled (after the minimum-interval floor).
class ReviewResult {
  const ReviewResult({required this.card, required this.scheduledDays});

  final Card card;

  /// Days until [card.due], as scheduled (floored at
  /// [CardRules.minIntervalDays]).
  final double scheduledDays;
}

/// Domain rules for scheduling. Single source of truth — surfaced to
/// clients through [Limits].
abstract final class CardRules {
  /// Desired retention passed to FSRS when scheduling.
  static const double desiredRetention = 0.9;

  /// Minimum scheduled interval, in days. Raw FSRS-7 schedules a
  /// failed new card seconds out; Glyph floors every interval at one
  /// day so a failed card never returns the same day.
  static const int minIntervalDays = 1;

  /// Cards with at least this many lapses are leeches: the backend
  /// suspends them — they leave the due list (Anki's default
  /// threshold). Suspension is a due-list filter; [Card] data is
  /// untouched.
  static const int leechLimit = 8;
}

/// The FSRS learning phase of a card, derived from its scheduling
/// columns. Glyph stores no explicit state enum — with only two grades
/// (Pass/Fail) and a one-day minimum interval the phase is an
/// approximation, documented here so every backend derives it the
/// same way:
/// - [CardPhase.newCard]: never reviewed (reps == 0).
/// - [CardPhase.learning]: still acquiring — every review so far was
///   a Fail, or the stability is below the minimum interval (only a
///   short-term trace exists).
/// - [CardPhase.relearning]: had passed before, but the most recent
///   grade was a Fail.
/// - [CardPhase.review]: graduated — the most recent grade was a Pass
///   with stability at or above the minimum interval.
enum CardPhase { newCard, learning, review, relearning }

/// Derives the phase of [card]. [lastGradeFail] is whether the card's
/// most recent review (from the review log) was a Fail; pass `false`
/// when the log has no row for the card.
CardPhase classifyCardPhase(Card card, {required bool lastGradeFail}) {
  if (card.isNew) return CardPhase.newCard;
  if (lastGradeFail) {
    // Every review was a Fail — still in initial acquisition.
    return card.lapses == card.reps
        ? CardPhase.learning
        : CardPhase.relearning;
  }
  return card.stability < CardRules.minIntervalDays
      ? CardPhase.learning
      : CardPhase.review;
}

/// The pure scheduling rule: grade [card] at [now], get the updated
/// card and the scheduled interval. No I/O — the backend persists the
/// result; tests exercise this directly.
///
/// The FSRS memory state evolves by FSRS-7's own math; the due date
/// is floored at [CardRules.minIntervalDays] and then fuzzed
/// Anki-style when a [random] is provided — the production backend
/// always provides one, tests may omit it for exact raw intervals.
class Scheduler {
  Scheduler({
    Fsrs? fsrs,
    math.Random? random,
    double desiredRetention = CardRules.desiredRetention,
    int minIntervalDays = CardRules.minIntervalDays,
  })  : _fsrs = fsrs ?? Fsrs(),
        _random = random,
        _desiredRetention = desiredRetention,
        _minIntervalDays = minIntervalDays;

  final Fsrs _fsrs;
  final math.Random? _random;
  final double _desiredRetention;
  final int _minIntervalDays;

  /// The FSRS instance this scheduler uses — exposed so backends can
  /// compute retrievability-based statistics with the active weights.
  Fsrs get fsrs => _fsrs;

  ReviewResult review(Card card, ReviewGrade grade, DateTime now) {
    final rating = grade.fsrsRating;
    final state = card.isNew
        ? _fsrs.initialState(rating)
        : _fsrs.nextState(
            card.memoryState,
            _elapsedDays(card, now),
            rating,
          );

    final raw = _fsrs.nextInterval(state, _desiredRetention);
    final floored =
        raw < _minIntervalDays ? _minIntervalDays.toDouble() : raw;
    final random = _random;
    final intervalDays = random == null
        ? floored
        : fuzzInterval(
            floored,
            random,
            minimum: _minIntervalDays,
          ).toDouble();
    final due = now.add(
      Duration(
        microseconds:
            (intervalDays * Duration.microsecondsPerDay).round(),
      ),
    );

    return ReviewResult(
      scheduledDays: intervalDays,
      card: Card(
        id: card.id,
        noteId: card.noteId,
        deckId: card.deckId,
        createdAt: card.createdAt,
        stability: state.stability,
        difficulty: state.difficulty,
        stabilityFast: state.stabilityFast,
        due: due,
        reps: card.reps + 1,
        lapses: card.lapses + (grade == ReviewGrade.fail ? 1 : 0),
        lastReview: now,
        // Scheduling never touches user state.
        suspended: card.suspended,
        flag: card.flag,
      ),
    );
  }

  /// Days since the card's last review (or creation, while new).
  /// Clamped at 0 — clock skew must not produce negative elapsed time.
  double _elapsedDays(Card card, DateTime now) => elapsedDays(card, now);
}

/// Days since the card's last review (or creation, while new), clamped
/// at 0. Shared by the [Scheduler] and the backend's review log so both
/// compute elapsed time identically.
double elapsedDays(Card card, DateTime now) {
  final last = card.lastReview ?? card.createdAt;
  final micros = now.difference(last).inMicroseconds;
  return micros <= 0 ? 0 : micros / Duration.microsecondsPerDay;
}
