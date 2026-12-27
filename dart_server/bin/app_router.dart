import 'package:shelf/shelf.dart';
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

/// Builds the full API router. Extracted from server.dart so tests can
/// drive the real handlers against an in-memory database.
Router buildAppRouter() {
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
