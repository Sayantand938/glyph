/// Card study operations for the Drift backend: suspend, flag, due
/// list, and review grading.
library;

import 'package:drift/drift.dart';

import '../../application/api_failure.dart';
import '../../application/contract.dart';
import '../../domain/card.dart';
import '../database.dart' as db;
import '../query_helpers.dart';
import '../row_mappers.dart';
import '../scheduler_state.dart';

/// Study operations: card suspend/flag, due-card listing, and review
/// grading through the FSRS scheduler.
class StudyStore {
  const StudyStore(this._db, this._schedulerState);

  final db.GlyphDatabase _db;
  final SchedulerState _schedulerState;

  Future<void> setCardSuspended(int cardId, bool suspended) async {
    final updated = await (_db.update(_db.cards)
          ..where((t) => t.id.equals(cardId)))
        .write(db.CardsCompanion(suspended: Value(suspended)));
    if (updated == 0) {
      throw ApiFailure(404, 'Card $cardId not found', field: 'cardId');
    }
  }

  Future<void> setCardFlag(int cardId, CardFlag flag) async {
    final updated = await (_db.update(_db.cards)
          ..where((t) => t.id.equals(cardId)))
        .write(db.CardsCompanion(flag: Value(flag.storageName)));
    if (updated == 0) {
      throw ApiFailure(404, 'Card $cardId not found', field: 'cardId');
    }
  }

  Future<StudyList> listDueCards(int deckId) async {
    await requireDeck(_db, deckId);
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
    final tags = await tagsByNoteId(_db, {for (final n in noteRows) n.id});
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

  Future<ReviewResult> reviewCard(int cardId, ReviewGrade grade) async {
    await _schedulerState.ensureWeightsLoaded();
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
    final result = _schedulerState.scheduler.review(before, grade, now);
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
}
