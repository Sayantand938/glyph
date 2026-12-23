/// Deck CRUD and stats for the Drift backend.
library;

import 'package:drift/drift.dart';

import '../../application/api_failure.dart';
import '../../application/contract.dart';
import '../../application/validation.dart';
import '../../domain/deck.dart';
import '../../domain/note.dart';
import '../database.dart' as db;
import '../deck_stats.dart';
import '../query_helpers.dart';
import '../scheduler_state.dart';

/// Deck operations: list, get, stats, create, rename, delete.
class DeckStore {
  const DeckStore(this._db, this._schedulerState);

  final db.GlyphDatabase _db;
  final SchedulerState _schedulerState;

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

  Future<DeckStatsDetail> getDeckStats(int deckId) async {
    await requireDeck(_db, deckId);
    await _schedulerState.ensureWeightsLoaded();
    return fetchDeckStatsDetail(
      _db,
      deckId,
      DateTime.now().toUtc(),
      _schedulerState.scheduler.fsrs,
    );
  }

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
      if (isUniqueViolation(e)) {
        throw ApiFailure(409, 'A deck named "$name" already exists',
            field: 'name');
      }
      rethrow;
    }
  }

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
}
