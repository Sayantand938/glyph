import 'package:shelf/shelf.dart';

import 'context.dart';

// ---- Review log handlers (for export/import) ----

Future<Response> getReviewLogsHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  if (deckId == null) return errorResponse('Invalid deck id.');

  final deck = await db.getDeckById(deckId);
  if (deck == null) return errorResponse('Deck not found.', status: 404);

  final logs = await db.getReviewLogsForDeck(deckId);
  return jsonResponse(logs.map((log) => {
    'id': log.id,
    'noteId': log.noteId,
    'rating': log.rating,
    'reviewedAt': log.reviewedAt.toIso8601String(),
    'reviewDurationMs': log.reviewDurationMs,
    'stateBefore': log.stateBefore,
    'stateAfter': log.stateAfter,
  }).toList());
}

Future<Response> createReviewLogHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  if (deckId == null) return errorResponse('Invalid deck id.');

  final body = await readJsonBody(req);
  final noteId = readInt(body, 'noteId');
  final rating = readInt(body, 'rating');
  final reviewedAtStr = readStr(body, 'reviewedAt');
  final reviewDurationMs = readInt(body, 'reviewDurationMs');
  final stateBefore = readInt(body, 'stateBefore');
  final stateAfter = readInt(body, 'stateAfter');

  if (noteId == null || rating == null || reviewedAtStr == null ||
      stateBefore == null || stateAfter == null) {
    return errorResponse(
      'Fields noteId, rating, reviewedAt, stateBefore, stateAfter are required.',
    );
  }

  final reviewedAt = DateTime.tryParse(reviewedAtStr);
  if (reviewedAt == null) return errorResponse('Invalid reviewedAt format.');

  await db.insertReviewLog(
    noteId: noteId,
    rating: rating,
    reviewedAt: reviewedAt,
    reviewDurationMs: reviewDurationMs,
    stateBefore: stateBefore,
    stateAfter: stateAfter,
  );
  return jsonResponse({'ok': true}, status: 201);
}
