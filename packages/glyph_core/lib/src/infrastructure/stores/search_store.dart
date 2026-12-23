/// Search (DSL query) execution for the Drift backend.
library;

import 'package:drift/drift.dart';

import '../../application/api_failure.dart';
import '../../application/contract.dart';
import '../../application/search/query_ast.dart';
import '../../application/search/query_evaluator.dart';
import '../../application/search/query_parser.dart';
import '../../domain/card.dart';
import '../database.dart' as db;
import '../query_helpers.dart';
import '../row_mappers.dart';

/// Executes DSL search queries against the database. Parse failures
/// surface as [ApiFailure] (400) with the position for inline display.
class SearchStore {
  const SearchStore(this._db);

  final db.GlyphDatabase _db;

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
    final tags = await tagsByNoteId(_db, {for (final r in rows) r.id});
    final cardStates = await cardStatesByNoteId(_db, {for (final r in rows) r.id});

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
}
