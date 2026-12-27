import 'dart:convert';
import 'dart:io';

import 'package:dart_engine/dart_engine.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:test/test.dart';

import '../bin/app_router.dart';
import '../bin/handlers/context.dart';

// Drives the REAL handlers (via buildAppRouter) against an in-memory DB.
// Exists because the old server_test.dart used inline mock handlers, which
// is why wrong-typed JSON fields escaped as unhandled 500s undetected.

void main() {
  late Router router;

  setUp(() async {
    db = GlyphDatabase.memory();
    mediaDir = await Directory.systemTemp.createTemp('glyph_test_media');
    router = buildAppRouter();
  });

  tearDown(() async {
    await db.close();
    if (await mediaDir.exists()) await mediaDir.delete(recursive: true);
  });

  Future<Response> call(
    String method,
    String path, {
    Object? body,
    Map<String, String> headers = const {'Content-Type': 'application/json'},
  }) {
    final req = Request(
      method,
      Uri.parse('http://localhost$path'),
      body: body == null
          ? null
          : (body is String ? body : jsonEncode(body)),
      headers: headers,
    );
    return router.call(req);
  }

  Future<Map<String, dynamic>> jsonBody(Response r) async =>
      jsonDecode(await r.readAsString()) as Map<String, dynamic>;

  Future<int> createDeck(String name) async {
    final r = await call('POST', '/api/decks', body: {'name': name});
    expect(r.statusCode, 201);
    return (await jsonBody(r))['id'] as int;
  }

  Future<int> createNote(int deckId, {Object? tags = 'a,b'}) async {
    final r = await call('POST', '/api/decks/$deckId/notes', body: {
      'question': 'Q?',
      'option1': 'A',
      'option2': 'B',
      'option3': 'C',
      'option4': 'D',
      'answer': 1,
      'explanation': 'why',
      'tags': tags,
    });
    expect(r.statusCode, 201);
    return (await jsonBody(r))['id'] as int;
  }

  group('wrong-typed JSON fields never escape as 500', () {
    test('POST /api/decks with name as int -> 400', () async {
      final r = await call('POST', '/api/decks', body: {'name': 123});
      expect(r.statusCode, 400);
    });

    test('POST /api/decks with JSON array body -> 400', () async {
      final r = await call('POST', '/api/decks', body: '[1,2,3]');
      expect(r.statusCode, 400);
    });

    test('POST note with tags as array -> 201, tags treated as absent',
        () async {
      final deckId = await createDeck('D');
      final r = await call('POST', '/api/decks/$deckId/notes', body: {
        'question': 'Q?',
        'option1': 'A',
        'option2': 'B',
        'option3': 'C',
        'option4': 'D',
        'answer': 1,
        'tags': ['x', 'y'],
      });
      expect(r.statusCode, 201);
      expect((await jsonBody(r))['tags'], isNull);
    });

    test('POST note with question as int -> 400', () async {
      final deckId = await createDeck('D');
      final r = await call('POST', '/api/decks/$deckId/notes', body: {
        'question': 42,
        'option1': 'A',
        'option2': 'B',
        'option3': 'C',
        'option4': 'D',
        'answer': 1,
      });
      expect(r.statusCode, 400);
    });

    test('POST review with noteId as string -> 400', () async {
      final deckId = await createDeck('D');
      final r = await call('POST', '/api/decks/$deckId/study/review',
          body: {'noteId': '1', 'selectedOption': 1});
      expect(r.statusCode, 400);
    });

    test('POST review with selectedOption as string -> 400', () async {
      final deckId = await createDeck('D');
      final noteId = await createNote(deckId);
      final r = await call('POST', '/api/decks/$deckId/study/review',
          body: {'noteId': noteId, 'selectedOption': '1'});
      expect(r.statusCode, 400);
    });

    test('POST review-logs with rating as string -> 400', () async {
      final deckId = await createDeck('D');
      final r = await call('POST', '/api/decks/$deckId/review-logs', body: {
        'noteId': 1,
        'rating': '3',
        'reviewedAt': DateTime.now().toIso8601String(),
        'stateBefore': 0,
        'stateAfter': 1,
      });
      expect(r.statusCode, 400);
    });

    test('PUT note fsrs with fsrsState as string -> 400', () async {
      final deckId = await createDeck('D');
      final noteId = await createNote(deckId);
      final r = await call('PUT', '/api/decks/$deckId/notes/$noteId/fsrs',
          body: {
            'fsrsState': '2',
            'fsrsDue': DateTime.now().toIso8601String(),
          });
      expect(r.statusCode, 400);
    });
  });

  group('error paths', () {
    test('GET nonexistent deck -> 404', () async {
      final r = await call('GET', '/api/decks/999');
      expect(r.statusCode, 404);
    });

    test('GET nonexistent note -> 404', () async {
      final deckId = await createDeck('D');
      final r = await call('GET', '/api/decks/$deckId/notes/999');
      expect(r.statusCode, 404);
    });

    test('POST deck with empty name -> 400', () async {
      final r = await call('POST', '/api/decks', body: {'name': '  '});
      expect(r.statusCode, 400);
    });

    test('POST note missing options -> 400', () async {
      final deckId = await createDeck('D');
      final r = await call('POST', '/api/decks/$deckId/notes',
          body: {'question': 'Q?', 'answer': 1});
      expect(r.statusCode, 400);
    });

    test('POST review with option out of range -> 400', () async {
      final deckId = await createDeck('D');
      final noteId = await createNote(deckId);
      final r = await call('POST', '/api/decks/$deckId/study/review',
          body: {'noteId': noteId, 'selectedOption': 9});
      expect(r.statusCode, 400);
    });

    test('GET study with invalid filter falls back to all', () async {
      final deckId = await createDeck('D');
      await createNote(deckId);
      final r = await call('GET', '/api/decks/$deckId/study?filter=bogus');
      expect(r.statusCode, 200);
      final body = await jsonBody(r);
      expect(body['nextCard'], isNotNull);
    });
  });

  group('full study flow', () {
    test('create -> study -> review correct/wrong -> stats -> cascade delete',
        () async {
      final deckId = await createDeck('Flow');
      final noteId = await createNote(deckId);

      // Study session returns the new card.
      var r = await call('GET', '/api/decks/$deckId/study?filter=all');
      expect(r.statusCode, 200);
      var body = await jsonBody(r);
      expect(body['nextCard']['id'], noteId);
      expect(body['stats']['newCount'], 1);

      // Correct answer -> Good (3).
      r = await call('POST', '/api/decks/$deckId/study/review',
          body: {'noteId': noteId, 'selectedOption': 1});
      expect(r.statusCode, 200);
      body = await jsonBody(r);
      expect(body['result']['correct'], true);
      expect(body['result']['rating'], 3);

      // Wrong answer -> Again (1).
      r = await call('POST', '/api/decks/$deckId/study/review',
          body: {'noteId': noteId, 'selectedOption': 2});
      expect(r.statusCode, 200);
      body = await jsonBody(r);
      expect(body['result']['correct'], false);
      expect(body['result']['rating'], 1);

      // Stats reflect both reviews.
      r = await call('GET', '/api/decks/$deckId/stats');
      body = await jsonBody(r);
      expect(body['totalReviews'], 2);

      // Review logs recorded.
      r = await call('GET', '/api/decks/$deckId/review-logs');
      expect(r.statusCode, 200);
      final logs = jsonDecode(await r.readAsString()) as List;
      expect(logs.length, 2);

      // Update note persists.
      r = await call('PUT', '/api/decks/$deckId/notes/$noteId',
          body: {'question': 'Q2?'});
      expect(r.statusCode, 200);
      expect((await jsonBody(r))['question'], 'Q2?');

      // Delete deck cascades to notes.
      r = await call('DELETE', '/api/decks/$deckId');
      expect(r.statusCode, 204);
      r = await call('GET', '/api/decks/$deckId/notes/$noteId');
      expect(r.statusCode, 404);
    });

    test('study filter=new excludes reviewed cards', () async {
      final deckId = await createDeck('D');
      final noteId = await createNote(deckId);
      await call('POST', '/api/decks/$deckId/study/review',
          body: {'noteId': noteId, 'selectedOption': 1});
      final r = await call('GET', '/api/decks/$deckId/study?filter=new');
      final body = await jsonBody(r);
      expect(body['nextCard'], isNull);
      expect(body['stats']['newCount'], 0);
    });
  });
}
