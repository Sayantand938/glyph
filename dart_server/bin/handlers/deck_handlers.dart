import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'context.dart';

// ---- Deck handlers ----

Future<Response> listDecksHandler(Request req) async {
  final decks = await db.getDecksWithNoteCounts();
  final result = <Map<String, dynamic>>[];
  for (final d in decks) {
    final stats = await db.getDeckStudyStats(d.deck.id);
    result.add(deckToJson(
      d.deck,
      noteCount: d.noteCount,
      newCount: stats.newCount,
      dueCount: stats.dueCount,
    ));
  }
  return jsonResponse(result);
}

Future<Response> createDeckHandler(Request req) async {
  final body = await readJsonBody(req);
  final name = body['name'] as String?;

  if (name == null || name.trim().isEmpty) {
    return errorResponse('Field "name" is required and must be non-empty.');
  }

  final id = await db.createDeck(name);
  final deck = await db.getDeckById(id);
  return jsonResponse(deckToJson(deck!), status: 201);
}

Future<Response> getDeckHandler(Request req) async {
  final id = parseId(req, 'id');
  if (id == null) return errorResponse('Invalid deck id.');

  final deck = await db.getDeckById(id);
  if (deck == null) return errorResponse('Deck not found.', status: 404);
  return jsonResponse(deckToJson(deck));
}

Future<Response> updateDeckHandler(Request req) async {
  final id = parseId(req, 'id');
  if (id == null) return errorResponse('Invalid deck id.');

  final body = await readJsonBody(req);
  final name = body['name'] as String?;
  if (name == null || name.trim().isEmpty) {
    return errorResponse('Field "name" is required and must be non-empty.');
  }

  final updated = await db.updateDeck(id, name);
  if (!updated) return errorResponse('Deck not found.', status: 404);

  final deck = await db.getDeckById(id);
  return jsonResponse(deckToJson(deck!));
}

Future<Response> deleteDeckHandler(Request req) async {
  final id = parseId(req, 'id');
  if (id == null) return errorResponse('Invalid deck id.');

  final deleted = await db.deleteDeck(id);
  if (!deleted) return errorResponse('Deck not found.', status: 404);
  return Response(204);
}

Future<Response> searchDecksHandler(Request req) async {
  final query = req.params['query'] ?? '';
  final decks = await db.searchDecks(query);
  final counts = await db.getDecksWithNoteCounts();
  final countMap = {for (final d in counts) d.deck.id: d.noteCount};
  final result = <Map<String, dynamic>>[];
  for (final d in decks) {
    final stats = await db.getDeckStudyStats(d.id);
    result.add(deckToJson(
      d,
      noteCount: countMap[d.id] ?? 0,
      newCount: stats.newCount,
      dueCount: stats.dueCount,
    ));
  }
  return jsonResponse(result);
}
