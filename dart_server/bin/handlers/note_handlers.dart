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

  final question = readStr(body, 'question');
  final option1 = readStr(body, 'option1');
  final option2 = readStr(body, 'option2');
  final option3 = readStr(body, 'option3');
  final option4 = readStr(body, 'option4');
  final answer = readInt(body, 'answer');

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
    explanation: readStr(body, 'explanation'),
    tags: readStr(body, 'tags'),
    contentFormat: readStr(body, 'contentFormat') ?? 'markdown',
    imagePath: readStr(body, 'imagePath'),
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
  final answer = readInt(body, 'answer');

  if (answer != null && (answer < 1 || answer > 4)) {
    return errorResponse('Field "answer" must be between 1 and 4.');
  }

  final updated = await db.updateNote(
    noteId,
    question: readStr(body, 'question'),
    option1: readStr(body, 'option1'),
    option2: readStr(body, 'option2'),
    option3: readStr(body, 'option3'),
    option4: readStr(body, 'option4'),
    answer: answer,
    explanation: readStr(body, 'explanation'),
    tags: readStr(body, 'tags'),
    contentFormat: readStr(body, 'contentFormat'),
    imagePath: readStr(body, 'imagePath'),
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
  final fsrsState = readInt(body, 'fsrsState');
  final fsrsDueStr = readStr(body, 'fsrsDue');

  if (fsrsState == null || fsrsDueStr == null) {
    return errorResponse('Fields fsrsState and fsrsDue are required.');
  }

  final fsrsDue = DateTime.tryParse(fsrsDueStr);
  if (fsrsDue == null) return errorResponse('Invalid fsrsDue format.');

  final fsrsLastReviewStr = readStr(body, 'fsrsLastReview');
  final fsrsLastReview = fsrsLastReviewStr != null
      ? DateTime.tryParse(fsrsLastReviewStr)
      : null;

  final ok = await db.restoreNoteFsrsState(
    noteId,
    fsrsState: fsrsState,
    fsrsStep: readInt(body, 'fsrsStep'),
    fsrsStability: readDouble(body, 'fsrsStability'),
    fsrsDifficulty: readDouble(body, 'fsrsDifficulty'),
    fsrsDue: fsrsDue,
    fsrsLastReview: fsrsLastReview,
  );

  if (!ok) return errorResponse('Note not found.', status: 404);
  return jsonResponse({'ok': true});
}
