import 'package:shelf/shelf.dart';

import 'context.dart';

// ---- Note handlers ----

Future<Response> listNotesHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  if (deckId == null) return errorResponse('Invalid deck id.');

  final deck = await db.getDeckById(deckId);
  if (deck == null) return errorResponse('Deck not found.', status: 404);

  final notes = await db.getNotesForDeck(deckId);
  return jsonResponse(notes.map(noteToJson).toList());
}

Future<Response> createNoteHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  if (deckId == null) return errorResponse('Invalid deck id.');

  final deck = await db.getDeckById(deckId);
  if (deck == null) return errorResponse('Deck not found.', status: 404);

  final body = await readJsonBody(req);

  final question = body['question'] as String?;
  final option1 = body['option1'] as String?;
  final option2 = body['option2'] as String?;
  final option3 = body['option3'] as String?;
  final option4 = body['option4'] as String?;
  final answer = body['answer'] as int?;

  if (question == null || question.trim().isEmpty) {
    return errorResponse('Field "question" is required.');
  }
  if (option1 == null || option1.trim().isEmpty ||
      option2 == null || option2.trim().isEmpty ||
      option3 == null || option3.trim().isEmpty ||
      option4 == null || option4.trim().isEmpty) {
    return errorResponse('All four options (option1-option4) are required.');
  }
  if (answer == null || answer < 1 || answer > 4) {
    return errorResponse('Field "answer" must be an integer between 1 and 4.');
  }

  final id = await db.createNote(
    deckId,
    question: question,
    option1: option1,
    option2: option2,
    option3: option3,
    option4: option4,
    answer: answer,
    explanation: body['explanation'] as String?,
    tags: body['tags'] as String?,
    contentFormat: body['contentFormat'] as String? ?? 'markdown',
    imagePath: body['imagePath'] as String?,
  );
  final note = await db.getNoteById(id);
  return jsonResponse(noteToJson(note!), status: 201);
}

Future<Response> getNoteHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  final noteId = parseId(req, 'noteId');
  if (deckId == null || noteId == null) return errorResponse('Invalid id.');

  final note = await db.getNoteById(noteId);
  if (note == null || note.deckId != deckId) {
    return errorResponse('Note not found.', status: 404);
  }
  return jsonResponse(noteToJson(note));
}

Future<Response> updateNoteHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  final noteId = parseId(req, 'noteId');
  if (deckId == null || noteId == null) return errorResponse('Invalid id.');

  final existing = await db.getNoteById(noteId);
  if (existing == null || existing.deckId != deckId) {
    return errorResponse('Note not found.', status: 404);
  }

  final body = await readJsonBody(req);
  final answer = body['answer'] as int?;

  if (answer != null && (answer < 1 || answer > 4)) {
    return errorResponse('Field "answer" must be between 1 and 4.');
  }

  final updated = await db.updateNote(
    noteId,
    question: body['question'] as String?,
    option1: body['option1'] as String?,
    option2: body['option2'] as String?,
    option3: body['option3'] as String?,
    option4: body['option4'] as String?,
    answer: answer,
    explanation: body['explanation'] as String?,
    tags: body['tags'] as String?,
    contentFormat: body['contentFormat'] as String?,
    imagePath: body['imagePath'] as String?,
  );
  if (!updated) return errorResponse('Note not found.', status: 404);

  final note = await db.getNoteById(noteId);
  return jsonResponse(noteToJson(note!));
}

Future<Response> deleteNoteHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  final noteId = parseId(req, 'noteId');
  if (deckId == null || noteId == null) return errorResponse('Invalid id.');

  final existing = await db.getNoteById(noteId);
  if (existing == null || existing.deckId != deckId) {
    return errorResponse('Note not found.', status: 404);
  }

  await db.deleteNote(noteId);
  return Response(204);
}

Future<Response> restoreFsrsHandler(Request req) async {
  final deckId = parseId(req, 'deckId');
  final noteId = parseId(req, 'noteId');
  if (deckId == null || noteId == null) {
    return errorResponse('Invalid deck or note id.');
  }

  final body = await readJsonBody(req);
  final fsrsState = body['fsrsState'] as int?;
  final fsrsDueStr = body['fsrsDue'] as String?;

  if (fsrsState == null || fsrsDueStr == null) {
    return errorResponse('Fields fsrsState and fsrsDue are required.');
  }

  final fsrsDue = DateTime.tryParse(fsrsDueStr);
  if (fsrsDue == null) return errorResponse('Invalid fsrsDue format.');

  final fsrsLastReviewStr = body['fsrsLastReview'] as String?;
  final fsrsLastReview = fsrsLastReviewStr != null
      ? DateTime.tryParse(fsrsLastReviewStr)
      : null;

  final ok = await db.restoreNoteFsrsState(
    noteId,
    fsrsState: fsrsState,
    fsrsStep: body['fsrsStep'] as int?,
    fsrsStability: (body['fsrsStability'] as num?)?.toDouble(),
    fsrsDifficulty: (body['fsrsDifficulty'] as num?)?.toDouble(),
    fsrsDue: fsrsDue,
    fsrsLastReview: fsrsLastReview,
  );

  if (!ok) return errorResponse('Note not found.', status: 404);
  return jsonResponse({'ok': true});
}
