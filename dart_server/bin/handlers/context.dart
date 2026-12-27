import 'dart:convert';
import 'dart:io';

import 'package:dart_engine/dart_engine.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// Shared database instance — initialized in main() before the server starts.
/// Plain `late` (not `late final`) so tests can inject an in-memory database.
late GlyphDatabase db;

/// Media folder for note images — sibling of the database file
/// (data/media/). Initialized in main(); image bytes live here on disk,
/// the notes table stores only the relative path (`media/<file>`).
late Directory mediaDir;

// ---- JSON helpers ----

Map<String, dynamic> deckToJson(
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

Map<String, dynamic> noteToJson(Note note) => {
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
      'imagePath': note.imagePath,
      'fsrsState': note.fsrsState,
      'fsrsDue': note.fsrsDue.toIso8601String(),
      'fsrsLastReview': note.fsrsLastReview?.toIso8601String(),
      'fsrsStability': note.fsrsStability,
      'fsrsDifficulty': note.fsrsDifficulty,
      'createdAt': note.createdAt.toIso8601String(),
      'updatedAt': note.updatedAt.toIso8601String(),
    };

Future<Map<String, dynamic>> readJsonBody(Request req) async {
  try {
    final body = await req.readAsString();
    if (body.isEmpty) return {};
    final decoded = jsonDecode(body);
    // A JSON body that isn't an object (e.g. an array) reads as empty
    // rather than throwing a TypeError that escapes as a 500.
    return decoded is Map<String, dynamic> ? decoded : {};
  } on FormatException {
    return {};
  }
}

/// Safe JSON field readers — a wrong-typed field reads as null (absent)
/// instead of throwing a type-cast TypeError that escapes as a 500.
/// Required-field validation in the handlers turns null into a 400.
String? readStr(Map<String, dynamic> body, String key) {
  final v = body[key];
  return v is String ? v : null;
}

int? readInt(Map<String, dynamic> body, String key) {
  final v = body[key];
  if (v is int) return v;
  if (v is num && v == v.truncateToDouble()) return v.toInt();
  return null;
}

double? readDouble(Map<String, dynamic> body, String key) {
  final v = body[key];
  return v is num ? v.toDouble() : null;
}

Response jsonResponse(Object body, {int status = 200}) {
  return Response(
    status,
    body: jsonEncode(body),
    headers: {'Content-Type': 'application/json'},
  );
}

Response errorResponse(String message, {int status = 400}) {
  return jsonResponse({'error': message}, status: status);
}

/// Reads the optional 'filter' query param ('all' | 'new' | 'due').
String studyFilter(Request req) {
  final filter = req.url.queryParameters['filter'] ?? 'all';
  return {'all', 'new', 'due'}.contains(filter) ? filter : 'all';
}

/// Parses a route param as int, returns null if invalid.
int? parseId(Request req, String param) {
  return int.tryParse(req.params[param] ?? '');
}
