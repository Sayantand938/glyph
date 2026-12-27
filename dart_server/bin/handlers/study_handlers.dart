import 'package:shelf/shelf.dart';

import 'context.dart';

// ---- Study handlers (FSRS-6) ----

Future<Response> getStudyHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  if (deckId == null) return errorResponse('Invalid deck id.');

  final deck = await db.getDeckById(deckId);
  if (deck == null) return errorResponse('Deck not found.', status: 404);

  final stats = await db.getDeckStudyStats(deckId);
  final nextCard = await db.getNextStudyCard(deckId, studyFilter(req));

  return jsonResponse({
    'deck': deckToJson(deck),
    'stats': {
      'total': stats.total,
      'newCount': stats.newCount,
      'dueCount': stats.dueCount,
    },
    'nextCard': nextCard != null ? noteToJson(nextCard) : null,
  });
}

Future<Response> reviewCardHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  if (deckId == null) return errorResponse('Invalid deck id.');

  final body = await readJsonBody(req);
  final noteId = readInt(body, 'noteId');
  final selectedOption = readInt(body, 'selectedOption');
  final reviewDurationMs = readInt(body, 'reviewDurationMs');

  if (noteId == null) return errorResponse('Field "noteId" is required.');
  if (selectedOption == null || selectedOption < 1 || selectedOption > 4) {
    return errorResponse('Field "selectedOption" must be an integer between 1 and 4.');
  }

  final note = await db.getNoteById(noteId);
  if (note == null || note.deckId != deckId) {
    return errorResponse('Note not found in this deck.', status: 404);
  }

  final result = await db.reviewCard(
    noteId: noteId,
    selectedOption: selectedOption,
    reviewDurationMs: reviewDurationMs,
  );

  final nextCard = await db.getNextStudyCard(deckId, studyFilter(req));
  final stats = await db.getDeckStudyStats(deckId);

  return jsonResponse({
    'result': {
      'noteId': result.noteId,
      'correct': result.correct,
      'correctAnswer': result.correctAnswer,
      'selectedOption': result.selectedOption,
      'rating': result.rating,
      'newDue': result.newDue.toIso8601String(),
      'newState': result.newState,
      'stability': result.stability,
      'difficulty': result.difficulty,
      'explanation': result.explanation,
    },
    'nextCard': nextCard != null ? noteToJson(nextCard) : null,
    'stats': {
      'total': stats.total,
      'newCount': stats.newCount,
      'dueCount': stats.dueCount,
    },
  });
}

Future<Response> getDeckStatsHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  if (deckId == null) return errorResponse('Invalid deck id.');

  final deck = await db.getDeckById(deckId);
  if (deck == null) return errorResponse('Deck not found.', status: 404);

  final stats = await db.getDeckDetailedStats(deckId);
  return jsonResponse({
    'total': stats.total,
    'newCount': stats.newCount,
    'learningCount': stats.learningCount,
    'reviewCount': stats.reviewCount,
    'dueCount': stats.dueCount,
    'totalReviews': stats.totalReviews,
    'retentionRate': stats.retentionRate,
    'avgStability': stats.avgStability,
    'reviewsPerDay': stats.reviewsPerDay,
    'dueForecast': stats.dueForecast,
  });
}
