/// Shared query helpers for the Drift backend stores.
///
/// Top-level functions used across multiple stores: deck existence
/// checks, tag reconstruction, card state lookups, and unique-
/// constraint detection. Kept out of the store classes so they stay
/// focused on their own concern.
library;

import 'package:drift/drift.dart';

import '../application/api_failure.dart';
import '../domain/card.dart';
import 'database.dart' as db;

/// Throws [ApiFailure] (404) when the deck does not exist.
Future<void> requireDeck(db.GlyphDatabase db, int deckId) async {
  final row = await (db.select(db.decks)..where((t) => t.id.equals(deckId)))
      .getSingleOrNull();
  if (row == null) {
    throw ApiFailure(404, 'Deck $deckId not found', field: 'deckId');
  }
}

/// Tags for the given note ids as comma-separated strings keyed by
/// note id — reconstructed from the normalized tables (v6).
Future<Map<int, String>> tagsByNoteId(
  db.GlyphDatabase db,
  Set<int> noteIds,
) async {
  if (noteIds.isEmpty) return {};
  final rows = await (db.select(db.noteTags).join([
    innerJoin(db.tags, db.tags.id.equalsExp(db.noteTags.tagId)),
  ])..where(db.noteTags.noteId.isIn(noteIds.toList())))
      .get();
  final names = <int, List<String>>{};
  for (final row in rows) {
    final join = row.readTable(db.noteTags);
    final tag = row.readTable(db.tags);
    names.putIfAbsent(join.noteId, () => []).add(tag.name);
  }
  return {for (final e in names.entries) e.key: e.value.join(',')};
}

/// Card user state for browse rows.
class CardState {
  const CardState({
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

/// Card user state (id, suspended, flag) keyed by note id — the 1:1
/// generation rule makes note id the natural lookup key.
Future<Map<int, CardState>> cardStatesByNoteId(
  db.GlyphDatabase db,
  Set<int> noteIds,
) async {
  if (noteIds.isEmpty) return {};
  final rows = await (db.select(db.cards)
        ..where((t) => t.noteId.isIn(noteIds.toList())))
      .get();
  return {
    for (final r in rows)
      r.noteId: CardState(
        cardId: r.id,
        suspended: r.suspended,
        flag: CardFlag.fromStorage(r.flag),
        reps: r.reps,
        lapses: r.lapses,
        due: r.due,
      ),
  };
}

/// Whether [e] is a SQLite unique-constraint violation. Used for
/// race-safe duplicate detection: the unique index is the final
/// arbiter when two creates race.
bool isUniqueViolation(Object e) {
  final msg = e.toString().toLowerCase();
  return msg.contains('unique') || msg.contains('constraint');
}
