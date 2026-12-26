import 'dart:convert';
import 'dart:io';

import 'package:dart_engine/dart_engine.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_router/shelf_router.dart';

late final GlyphDatabase _db;

// Configure routes.
late final Router _router;

void _setupRouter() {
  _router = Router()
    // Health
    ..get('/', _rootHandler)
    // Decks
    ..get('/api/decks', _listDecksHandler)
    ..post('/api/decks', _createDeckHandler)
    ..get('/api/decks/<id>', _getDeckHandler)
    ..put('/api/decks/<id>', _updateDeckHandler)
    ..delete('/api/decks/<id>', _deleteDeckHandler)
    ..get('/api/decks/search/<query>', _searchDecksHandler)
    // Study (FSRS-6)
    ..get('/api/decks/<deckId>/study', _getStudyHandler)
    ..post('/api/decks/<deckId>/study/review', _reviewCardHandler)
    ..get('/api/decks/<deckId>/stats', _getDeckStatsHandler)
    ..get('/api/decks/<deckId>/review-logs', _getReviewLogsHandler)
    ..post('/api/decks/<deckId>/review-logs', _createReviewLogHandler)
    // Notes (nested under decks)
    ..get('/api/decks/<deckId>/notes', _listNotesHandler)
    ..post('/api/decks/<deckId>/notes', _createNoteHandler)
    ..get('/api/decks/<deckId>/notes/<noteId>', _getNoteHandler)
    ..put('/api/decks/<deckId>/notes/<noteId>', _updateNoteHandler)
    ..put('/api/decks/<deckId>/notes/<noteId>/fsrs', _restoreFsrsHandler)
    ..delete('/api/decks/<deckId>/notes/<noteId>', _deleteNoteHandler);
}

Response _rootHandler(Request req) {
  return Response.ok(
    jsonEncode({'service': 'glyph-server', 'status': 'ok'}),
    headers: {'Content-Type': 'application/json'},
  );
}

// ---- Deck handlers ----

Future<Response> _listDecksHandler(Request req) async {
  final decks = await _db.getDecksWithNoteCounts();
  final result = <Map<String, dynamic>>[];
  for (final d in decks) {
    final stats = await _db.getDeckStudyStats(d.deck.id);
    result.add(_deckToJson(
      d.deck,
      noteCount: d.noteCount,
      newCount: stats.newCount,
      dueCount: stats.dueCount,
    ));
  }
  return _jsonResponse(result);
}

Future<Response> _createDeckHandler(Request req) async {
  final body = await _readJsonBody(req);
  final name = body['name'] as String?;

  if (name == null || name.trim().isEmpty) {
    return _jsonResponse(
      {'error': 'Field "name" is required and must be non-empty.'},
      status: 400,
    );
  }

  final id = await _db.createDeck(name);
  final deck = await _db.getDeckById(id);
  return _jsonResponse(_deckToJson(deck!), status: 201);
}

Future<Response> _getDeckHandler(Request req) async {
  final id = int.tryParse(req.params['id'] ?? '');
  if (id == null) {
    return _jsonResponse({'error': 'Invalid deck id.'}, status: 400);
  }

  final deck = await _db.getDeckById(id);
  if (deck == null) {
    return _jsonResponse({'error': 'Deck not found.'}, status: 404);
  }
  return _jsonResponse(_deckToJson(deck));
}

Future<Response> _updateDeckHandler(Request req) async {
  final id = int.tryParse(req.params['id'] ?? '');
  if (id == null) {
    return _jsonResponse({'error': 'Invalid deck id.'}, status: 400);
  }

  final body = await _readJsonBody(req);
  final name = body['name'] as String?;
  if (name == null || name.trim().isEmpty) {
    return _jsonResponse(
      {'error': 'Field "name" is required and must be non-empty.'},
      status: 400,
    );
  }

  final updated = await _db.updateDeck(id, name);
  if (!updated) {
    return _jsonResponse({'error': 'Deck not found.'}, status: 404);
  }

  final deck = await _db.getDeckById(id);
  return _jsonResponse(_deckToJson(deck!));
}

Future<Response> _deleteDeckHandler(Request req) async {
  final id = int.tryParse(req.params['id'] ?? '');
  if (id == null) {
    return _jsonResponse({'error': 'Invalid deck id.'}, status: 400);
  }

  final deleted = await _db.deleteDeck(id);
  if (!deleted) {
    return _jsonResponse({'error': 'Deck not found.'}, status: 404);
  }
  return Response(204);
}

Future<Response> _searchDecksHandler(Request req) async {
  final query = req.params['query'] ?? '';
  final decks = await _db.searchDecks(query);
  final counts = await _db.getDecksWithNoteCounts();
  final countMap = {for (final d in counts) d.deck.id: d.noteCount};
  final result = <Map<String, dynamic>>[];
  for (final d in decks) {
    final stats = await _db.getDeckStudyStats(d.id);
    result.add(_deckToJson(
      d,
      noteCount: countMap[d.id] ?? 0,
      newCount: stats.newCount,
      dueCount: stats.dueCount,
    ));
  }
  return _jsonResponse(result);
}

// ---- Study handlers (FSRS-6) ----

Future<Response> _getStudyHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  if (deckId == null) {
    return _jsonResponse({'error': 'Invalid deck id.'}, status: 400);
  }

  final deck = await _db.getDeckById(deckId);
  if (deck == null) {
    return _jsonResponse({'error': 'Deck not found.'}, status: 404);
  }

  final stats = await _db.getDeckStudyStats(deckId);
  final nextCard = await _db.getNextStudyCard(deckId, _studyFilter(req));

  return _jsonResponse({
    'deck': _deckToJson(deck),
    'stats': {
      'total': stats.total,
      'newCount': stats.newCount,
      'dueCount': stats.dueCount,
    },
    'nextCard': nextCard != null ? _noteToJson(nextCard) : null,
  });
}

Future<Response> _reviewCardHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  if (deckId == null) {
    return _jsonResponse({'error': 'Invalid deck id.'}, status: 400);
  }

  final body = await _readJsonBody(req);
  final noteId = body['noteId'] as int?;
  final selectedOption = body['selectedOption'] as int?;
  final reviewDurationMs = body['reviewDurationMs'] as int?;

  if (noteId == null) {
    return _jsonResponse({'error': 'Field "noteId" is required.'}, status: 400);
  }
  if (selectedOption == null || selectedOption < 1 || selectedOption > 4) {
    return _jsonResponse(
      {'error': 'Field "selectedOption" must be an integer between 1 and 4.'},
      status: 400,
    );
  }

  // Verify the note belongs to this deck
  final note = await _db.getNoteById(noteId);
  if (note == null || note.deckId != deckId) {
    return _jsonResponse({'error': 'Note not found in this deck.'}, status: 404);
  }

  final result = await _db.reviewCard(
    noteId: noteId,
    selectedOption: selectedOption,
    reviewDurationMs: reviewDurationMs,
  );

  // Fetch the next due card (respecting the same study filter)
  final nextCard = await _db.getNextStudyCard(deckId, _studyFilter(req));
  final stats = await _db.getDeckStudyStats(deckId);

  return _jsonResponse({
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
    'nextCard': nextCard != null ? _noteToJson(nextCard) : null,
    'stats': {
      'total': stats.total,
      'newCount': stats.newCount,
      'dueCount': stats.dueCount,
    },
  });
}

Future<Response> _getDeckStatsHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  if (deckId == null) {
    return _jsonResponse({'error': 'Invalid deck id.'}, status: 400);
  }

  final deck = await _db.getDeckById(deckId);
  if (deck == null) {
    return _jsonResponse({'error': 'Deck not found.'}, status: 404);
  }

  final stats = await _db.getDeckDetailedStats(deckId);
  return _jsonResponse({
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

// ---- Review log handlers (for export/import) ----

Future<Response> _getReviewLogsHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  if (deckId == null) {
    return _jsonResponse({'error': 'Invalid deck id.'}, status: 400);
  }

  final deck = await _db.getDeckById(deckId);
  if (deck == null) {
    return _jsonResponse({'error': 'Deck not found.'}, status: 404);
  }

  final logs = await _db.getReviewLogsForDeck(deckId);
  return _jsonResponse(logs.map((log) => {
    'id': log.id,
    'noteId': log.noteId,
    'rating': log.rating,
    'reviewedAt': log.reviewedAt.toIso8601String(),
    'reviewDurationMs': log.reviewDurationMs,
    'stateBefore': log.stateBefore,
    'stateAfter': log.stateAfter,
  }).toList());
}

Future<Response> _createReviewLogHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  if (deckId == null) {
    return _jsonResponse({'error': 'Invalid deck id.'}, status: 400);
  }

  final body = await _readJsonBody(req);
  final noteId = body['noteId'] as int?;
  final rating = body['rating'] as int?;
  final reviewedAtStr = body['reviewedAt'] as String?;
  final reviewDurationMs = body['reviewDurationMs'] as int?;
  final stateBefore = body['stateBefore'] as int?;
  final stateAfter = body['stateAfter'] as int?;

  if (noteId == null || rating == null || reviewedAtStr == null ||
      stateBefore == null || stateAfter == null) {
    return _jsonResponse(
      {'error': 'Fields noteId, rating, reviewedAt, stateBefore, stateAfter are required.'},
      status: 400,
    );
  }

  final reviewedAt = DateTime.tryParse(reviewedAtStr);
  if (reviewedAt == null) {
    return _jsonResponse({'error': 'Invalid reviewedAt format.'}, status: 400);
  }

  await _db.insertReviewLog(
    noteId: noteId,
    rating: rating,
    reviewedAt: reviewedAt,
    reviewDurationMs: reviewDurationMs,
    stateBefore: stateBefore,
    stateAfter: stateAfter,
  );
  return _jsonResponse({'ok': true}, status: 201);
}

Future<Response> _restoreFsrsHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  final noteId = int.tryParse(req.params['noteId'] ?? '');
  if (deckId == null || noteId == null) {
    return _jsonResponse({'error': 'Invalid deck or note id.'}, status: 400);
  }

  final body = await _readJsonBody(req);
  final fsrsState = body['fsrsState'] as int?;
  final fsrsDueStr = body['fsrsDue'] as String?;

  if (fsrsState == null || fsrsDueStr == null) {
    return _jsonResponse(
      {'error': 'Fields fsrsState and fsrsDue are required.'},
      status: 400,
    );
  }

  final fsrsDue = DateTime.tryParse(fsrsDueStr);
  if (fsrsDue == null) {
    return _jsonResponse({'error': 'Invalid fsrsDue format.'}, status: 400);
  }

  final fsrsLastReviewStr = body['fsrsLastReview'] as String?;
  final fsrsLastReview = fsrsLastReviewStr != null
      ? DateTime.tryParse(fsrsLastReviewStr)
      : null;

  final ok = await _db.restoreNoteFsrsState(
    noteId,
    fsrsState: fsrsState,
    fsrsStep: body['fsrsStep'] as int?,
    fsrsStability: (body['fsrsStability'] as num?)?.toDouble(),
    fsrsDifficulty: (body['fsrsDifficulty'] as num?)?.toDouble(),
    fsrsDue: fsrsDue,
    fsrsLastReview: fsrsLastReview,
  );

  if (!ok) {
    return _jsonResponse({'error': 'Note not found.'}, status: 404);
  }
  return _jsonResponse({'ok': true});
}

// ---- Note handlers ----

Future<Response> _listNotesHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  if (deckId == null) {
    return _jsonResponse({'error': 'Invalid deck id.'}, status: 400);
  }

  final deck = await _db.getDeckById(deckId);
  if (deck == null) {
    return _jsonResponse({'error': 'Deck not found.'}, status: 404);
  }

  final notes = await _db.getNotesForDeck(deckId);
  return _jsonResponse(notes.map(_noteToJson).toList());
}

Future<Response> _createNoteHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  if (deckId == null) {
    return _jsonResponse({'error': 'Invalid deck id.'}, status: 400);
  }

  final deck = await _db.getDeckById(deckId);
  if (deck == null) {
    return _jsonResponse({'error': 'Deck not found.'}, status: 404);
  }

  final body = await _readJsonBody(req);

  // Validate required MCQ fields
  final question = body['question'] as String?;
  final option1 = body['option1'] as String?;
  final option2 = body['option2'] as String?;
  final option3 = body['option3'] as String?;
  final option4 = body['option4'] as String?;
  final answer = body['answer'] as int?;

  if (question == null || question.trim().isEmpty) {
    return _jsonResponse({'error': 'Field "question" is required.'}, status: 400);
  }
  if (option1 == null || option1.trim().isEmpty ||
      option2 == null || option2.trim().isEmpty ||
      option3 == null || option3.trim().isEmpty ||
      option4 == null || option4.trim().isEmpty) {
    return _jsonResponse(
      {'error': 'All four options (option1-option4) are required.'},
      status: 400,
    );
  }
  if (answer == null || answer < 1 || answer > 4) {
    return _jsonResponse(
      {'error': 'Field "answer" must be an integer between 1 and 4.'},
      status: 400,
    );
  }

  final explanation = body['explanation'] as String?;
  final tags = body['tags'] as String?;
  final contentFormat = body['contentFormat'] as String? ?? 'markdown';

  final id = await _db.createNote(
    deckId,
    question: question,
    option1: option1,
    option2: option2,
    option3: option3,
    option4: option4,
    answer: answer,
    explanation: explanation,
    tags: tags,
    contentFormat: contentFormat,
  );
  final note = await _db.getNoteById(id);
  return _jsonResponse(_noteToJson(note!), status: 201);
}

Future<Response> _getNoteHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  final noteId = int.tryParse(req.params['noteId'] ?? '');
  if (deckId == null || noteId == null) {
    return _jsonResponse({'error': 'Invalid id.'}, status: 400);
  }

  final note = await _db.getNoteById(noteId);
  if (note == null || note.deckId != deckId) {
    return _jsonResponse({'error': 'Note not found.'}, status: 404);
  }
  return _jsonResponse(_noteToJson(note));
}

Future<Response> _updateNoteHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  final noteId = int.tryParse(req.params['noteId'] ?? '');
  if (deckId == null || noteId == null) {
    return _jsonResponse({'error': 'Invalid id.'}, status: 400);
  }

  final existing = await _db.getNoteById(noteId);
  if (existing == null || existing.deckId != deckId) {
    return _jsonResponse({'error': 'Note not found.'}, status: 404);
  }

  final body = await _readJsonBody(req);

  final question = body['question'] as String?;
  final option1 = body['option1'] as String?;
  final option2 = body['option2'] as String?;
  final option3 = body['option3'] as String?;
  final option4 = body['option4'] as String?;
  final answer = body['answer'] as int?;
  final explanation = body['explanation'] as String?;
  final tags = body['tags'] as String?;
  final contentFormat = body['contentFormat'] as String?;

  if (answer != null && (answer < 1 || answer > 4)) {
    return _jsonResponse(
      {'error': 'Field "answer" must be between 1 and 4.'},
      status: 400,
    );
  }

  final updated = await _db.updateNote(
    noteId,
    question: question,
    option1: option1,
    option2: option2,
    option3: option3,
    option4: option4,
    answer: answer,
    explanation: explanation,
    tags: tags,
    contentFormat: contentFormat,
  );
  if (!updated) {
    return _jsonResponse({'error': 'Note not found.'}, status: 404);
  }

  final note = await _db.getNoteById(noteId);
  return _jsonResponse(_noteToJson(note!));
}

Future<Response> _deleteNoteHandler(Request req) async {
  final deckId = int.tryParse(req.params['deckId'] ?? '');
  final noteId = int.tryParse(req.params['noteId'] ?? '');
  if (deckId == null || noteId == null) {
    return _jsonResponse({'error': 'Invalid id.'}, status: 400);
  }

  final existing = await _db.getNoteById(noteId);
  if (existing == null || existing.deckId != deckId) {
    return _jsonResponse({'error': 'Note not found.'}, status: 404);
  }

  await _db.deleteNote(noteId);
  return Response(204);
}

// ---- Helpers ----

/// Reads the optional 'filter' query param ('all' | 'new' | 'due').
/// Missing or unrecognized values default to 'all'.
String _studyFilter(Request req) {
  final filter = req.url.queryParameters['filter'] ?? 'all';
  return {'all', 'new', 'due'}.contains(filter) ? filter : 'all';
}

Map<String, dynamic> _deckToJson(
  Deck deck, {
  int? noteCount,
  int? newCount,
  int? dueCount,
}) =>
    {
      'id': deck.id,
      'name': deck.name,
      'noteCount': noteCount ?? 0,
      'newCount': newCount ?? 0,
      'dueCount': dueCount ?? 0,
      'createdAt': deck.createdAt.toIso8601String(),
      'updatedAt': deck.updatedAt.toIso8601String(),
    };

Map<String, dynamic> _noteToJson(Note note) => {
      'id': note.id,
      'deckId': note.deckId,
      'question': note.question,
      'option1': note.option1,
      'option2': note.option2,
      'option3': note.option3,
      'option4': note.option4,
      'answer': note.answer,
      'explanation': note.explanation,
      'tags': note.tags,
      'contentFormat': note.contentFormat,
      'fsrsState': note.fsrsState,
      'fsrsDue': note.fsrsDue.toIso8601String(),
      'fsrsLastReview': note.fsrsLastReview?.toIso8601String(),
      'fsrsStability': note.fsrsStability,
      'fsrsDifficulty': note.fsrsDifficulty,
      'createdAt': note.createdAt.toIso8601String(),
      'updatedAt': note.updatedAt.toIso8601String(),
    };

Future<Map<String, dynamic>> _readJsonBody(Request req) async {
  try {
    final body = await req.readAsString();
    if (body.isEmpty) return {};
    return jsonDecode(body) as Map<String, dynamic>;
  } on FormatException {
    return {};
  }
}

Response _jsonResponse(Object body, {int status = 200}) {
  return Response(
    status,
    body: jsonEncode(body),
    headers: {'Content-Type': 'application/json'},
  );
}

void main(List<String> args) async {
  // Open (or create) the SQLite database file.
  // Uses GLYPH_DB_PATH env var, defaults to the monorepo's data/ directory.
  final dbPath = Platform.environment['GLYPH_DB_PATH'] ?? '../data/glyph.db';
  _db = GlyphDatabase(dbPath);
  _setupRouter();

  final ip = InternetAddress.anyIPv4;
  final handler = Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(_corsMiddleware())
      .addHandler(_router.call);

  final port = int.parse(Platform.environment['PORT'] ?? '8899');
  final server = await serve(handler, ip, port);
  print('Glyph server listening on http://${server.address.host}:${server.port}');
  print('Database: $dbPath');
}

/// Adds CORS headers so the React dev server can call this API.
Middleware _corsMiddleware() {
  return (innerHandler) {
    return (request) async {
      if (request.method == 'OPTIONS') {
        return Response.ok('', headers: _corsHeaders);
      }
      final response = await innerHandler(request);
      return response.change(headers: _corsHeaders);
    };
  };
}

const _corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};
