import 'dart:io';

import 'package:dart_engine/dart_engine.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_router/shelf_router.dart';

import 'handlers/context.dart';
import 'handlers/deck_handlers.dart';
import 'handlers/study_handlers.dart';
import 'handlers/note_handlers.dart';
import 'handlers/review_log_handlers.dart';
import 'handlers/media_handlers.dart';

Response _rootHandler(Request req) {
  return jsonResponse({'service': 'glyph-server', 'status': 'ok'});
}

Router _setupRouter() {
  return Router()
    ..get('/', _rootHandler)
    // Decks
    ..get('/api/decks', listDecksHandler)
    ..post('/api/decks', createDeckHandler)
    ..get('/api/decks/<id>', getDeckHandler)
    ..put('/api/decks/<id>', updateDeckHandler)
    ..delete('/api/decks/<id>', deleteDeckHandler)
    ..get('/api/decks/search/<query>', searchDecksHandler)
    // Study (FSRS-6)
    ..get('/api/decks/<deckId>/study', getStudyHandler)
    ..post('/api/decks/<deckId>/study/review', reviewCardHandler)
    ..get('/api/decks/<deckId>/stats', getDeckStatsHandler)
    // Review logs
    ..get('/api/decks/<deckId>/review-logs', getReviewLogsHandler)
    ..post('/api/decks/<deckId>/review-logs', createReviewLogHandler)
    // Notes
    ..get('/api/decks/<deckId>/notes', listNotesHandler)
    ..post('/api/decks/<deckId>/notes', createNoteHandler)
    ..get('/api/decks/<deckId>/notes/<noteId>', getNoteHandler)
    ..put('/api/decks/<deckId>/notes/<noteId>', updateNoteHandler)
    ..put('/api/decks/<deckId>/notes/<noteId>/fsrs', restoreFsrsHandler)
    ..delete('/api/decks/<deckId>/notes/<noteId>', deleteNoteHandler)
    // Media (note images — files on disk, paths in the DB)
    ..post('/api/media', uploadMediaHandler)
    ..get('/media/<fileName>', getMediaHandler);
}

const _corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};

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

void main(List<String> args) async {
  final dbPath = Platform.environment['GLYPH_DB_PATH'] ?? '../data/glyph.db';
  db = GlyphDatabase(dbPath);
  mediaDir = Directory('${File(dbPath).parent.path}/media');
  await mediaDir.create(recursive: true);

  final handler = Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(_corsMiddleware())
      .addHandler(_setupRouter().call);

  final port = int.parse(Platform.environment['PORT'] ?? '8899');
  final server = await serve(handler, InternetAddress.anyIPv4, port);
  print('Glyph server listening on http://${server.address.host}:${server.port}');
  print('Database: $dbPath');
}
