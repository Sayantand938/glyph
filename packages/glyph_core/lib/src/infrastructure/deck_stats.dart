/// Per-deck card statistics for the home screen deck list.
///
/// One grouped query computes Total / New / Due for every deck at once
/// (filtered aggregates). Kept out of the backend class so it stays
/// small; infra-private — the wire type is [DeckSummary].
library;

import 'package:drift/drift.dart';

import '../application/contract.dart';
import '../domain/card.dart';
import '../domain/fsrs.dart';
import 'database.dart' as db;
import 'row_mappers.dart';

/// Live counts for one deck. New and due are disjoint: a new card
/// (reps == 0) is due immediately but counts as new, Anki-style.
/// [learned] is cards in the FSRS review (graduated) phase.
class DeckStats {
  const DeckStats({
    required this.total,
    required this.isNew,
    required this.due,
    required this.learned,
  });

  final int total;
  final int isNew;
  final int due;
  final int learned;
}

/// Latest review-log id per card for Fail (Again) and Pass (Good)
/// gradings, keyed by card id. Ids are compared instead of timestamps
/// because reviewed_at is stored with one-second precision — two
/// gradings inside the same second must still order correctly, and
/// autoincrement ids are insertion-ordered. A card absent from both
/// maps has never been reviewed.
Future<({Map<int, int> fail, Map<int, int> pass})> latestGradeIds(
  db.GlyphDatabase database,
  List<int> cardIds,
) async {
  final log = database.reviewLog;
  final fail = <int, int>{};
  final pass = <int, int>{};
  if (cardIds.isEmpty) return (fail: fail, pass: pass);

  Future<void> fillLatest(int rating, Map<int, int> target) async {
    final maxIdExp = log.id.max();
    final q = database.selectOnly(log)
      ..addColumns([log.cardId, maxIdExp])
      ..where(log.cardId.isIn(cardIds) & log.rating.equals(rating))
      ..groupBy([log.cardId]);
    for (final row in await q.get()) {
      final id = row.read(maxIdExp);
      if (id != null) target[row.read(log.cardId)!] = id;
    }
  }

  await fillLatest(1, fail); // FSRS Again == Glyph Fail
  await fillLatest(3, pass); // FSRS Good == Glyph Pass
  return (fail: fail, pass: pass);
}

/// Whether the card's most recent review was a Fail, from the latest
/// grade ids returned by [latestGradeIds].
bool lastGradeFailed(Map<int, int> fail, Map<int, int> pass, int cardId) {
  final lastFailId = fail[cardId];
  final lastPassId = pass[cardId];
  return lastFailId != null && (lastPassId == null || lastFailId > lastPassId);
}

/// Returns the card stats of every deck that has cards, keyed by deck
/// id. Decks without cards are absent — callers default to zeros.
///
/// Total / New / Due come from one grouped query. Learned needs each
/// card's phase, which depends on its latest grade, so those cards are
/// classified in Dart with the domain rule ([classifyCardPhase]).
Future<Map<int, DeckStats>> fetchDeckStats(
  db.GlyphDatabase database,
  DateTime now,
) async {
  final cards = database.cards;
  final totalExp = cards.id.count();
  final newExp = cards.id.count(filter: cards.reps.equals(0));
  // Due excludes suspended leeches, like listDueCards does.
  final dueExp = cards.id.count(
    filter: cards.reps.isBiggerThanValue(0) &
        cards.due.isSmallerOrEqualValue(now) &
        cards.lapses.isSmallerThanValue(CardRules.leechLimit),
  );

  final query = database.selectOnly(cards)
    ..addColumns([cards.deckId, totalExp, newExp, dueExp])
    ..groupBy([cards.deckId]);

  final cardRows = await database.select(cards).get();
  final grades = await latestGradeIds(
    database,
    [for (final r in cardRows) r.id],
  );
  final learnedByDeck = <int, int>{};
  for (final row in cardRows) {
    final card = toCard(row);
    if (classifyCardPhase(
          card,
          lastGradeFail: lastGradeFailed(grades.fail, grades.pass, card.id),
        ) ==
        CardPhase.review) {
      learnedByDeck.update(card.deckId, (v) => v + 1, ifAbsent: () => 1);
    }
  }

  final rows = await query.get();
  return {
    for (final row in rows)
      row.read(cards.deckId)!: DeckStats(
        total: row.read(totalExp) ?? 0,
        isNew: row.read(newExp) ?? 0,
        due: row.read(dueExp) ?? 0,
        learned: learnedByDeck[row.read(cards.deckId)!] ?? 0,
      ),
  };
}

/// The expanded statistics of one deck for [DeckStatsDetail]. All
/// aggregation happens here in SQL + Dart; the wire type is produced
/// verbatim for clients. [fsrs] must carry the active weights so
/// retrievability averages match scheduling.
Future<DeckStatsDetail> fetchDeckStatsDetail(
  db.GlyphDatabase database,
  int deckId,
  DateTime now,
  Fsrs fsrs,
) async {
  final cards = database.cards;
  final log = database.reviewLog;
  final cardRows = await (database.select(cards)
        ..where((t) => t.deckId.equals(deckId)))
      .get();
  final cardIds = [for (final r in cardRows) r.id];

  final noteCountExp = database.notes.id.count();
  final noteQuery = database.selectOnly(database.notes)
    ..addColumns([noteCountExp]);
  noteQuery.where(database.notes.deckId.equals(deckId));
  final totalNotes = (await noteQuery.getSingle()).read(noteCountExp) ?? 0;

  // Latest grade per card: the higher review-log id wins (see
  // [latestGradeIds] for why ids, not timestamps).
  final grades = await latestGradeIds(database, cardIds);

  // Review-log activity over the last 30 days (the 7-day count and
  // the retention rate are derived from the same rows in Dart).
  final since30 = now.subtract(const Duration(days: 30));
  final since7 = now.subtract(const Duration(days: 7));
  final recentRows = cardIds.isEmpty
      ? <db.ReviewLogData>[]
      : await (database.select(log)
            ..where((t) =>
                t.cardId.isIn(cardIds) &
                t.reviewedAt.isBiggerOrEqualValue(since30)))
          .get();
  var reviews7 = 0;
  var passes30 = 0;
  for (final r in recentRows) {
    if (!r.reviewedAt.isBefore(since7)) reviews7++;
    if (r.rating == 3) passes30++;
  }

  var newCount = 0;
  var learningCount = 0;
  var reviewCount = 0;
  var relearningCount = 0;
  var dueTodayCount = 0;
  var suspendedCount = 0;
  var leechCount = 0;
  var reviewedCards = 0;
  var stabilitySum = 0.0;
  var difficultySum = 0.0;
  var retrievabilitySum = 0.0;
  DateTime? nextDueAt;
  final flagCounts = {for (final f in CardFlag.values) f: 0};

  for (final row in cardRows) {
    final card = toCard(row);
    flagCounts[card.flag] = (flagCounts[card.flag] ?? 0) + 1;
    if (card.suspended) suspendedCount++;
    if (card.lapses >= CardRules.leechLimit) leechCount++;

    final lastGradeFail = lastGradeFailed(grades.fail, grades.pass, card.id);
    switch (classifyCardPhase(card, lastGradeFail: lastGradeFail)) {
      case CardPhase.newCard:
        newCount++;
      case CardPhase.learning:
        learningCount++;
      case CardPhase.review:
        reviewCount++;
      case CardPhase.relearning:
        relearningCount++;
    }

    // Active = leaves the due list only when suspended or a leech,
    // mirroring listDueCards.
    final active = !card.suspended && card.lapses < CardRules.leechLimit;
    if (active && !card.isNew && !card.due.isAfter(now)) dueTodayCount++;
    if (active &&
        card.due.isAfter(now) &&
        (nextDueAt == null || card.due.isBefore(nextDueAt))) {
      nextDueAt = card.due;
    }

    if (!card.isNew) {
      reviewedCards++;
      stabilitySum += card.stability;
      difficultySum += card.difficulty;
      retrievabilitySum += fsrs.currentRetrievability(
        card.memoryState,
        elapsedDays(card, now),
      );
    }
  }

  final reviews30 = recentRows.length;
  return DeckStatsDetail(
    totalNotes: totalNotes,
    totalCards: cardRows.length,
    newCount: newCount,
    learningCount: learningCount,
    reviewCount: reviewCount,
    relearningCount: relearningCount,
    dueTodayCount: dueTodayCount,
    nextDueAt: nextDueAt,
    avgStability: reviewedCards == 0 ? null : stabilitySum / reviewedCards,
    avgDifficulty:
        reviewedCards == 0 ? null : difficultySum / reviewedCards,
    avgRetrievability:
        reviewedCards == 0 ? null : retrievabilitySum / reviewedCards,
    reviewsLast7Days: reviews7,
    reviewsLast30Days: reviews30,
    retentionRate: reviews30 == 0 ? null : passes30 / reviews30,
    suspendedCount: suspendedCount,
    leechCount: leechCount,
    flagCounts: flagCounts,
  );
}
