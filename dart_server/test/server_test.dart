import 'dart:convert';

import 'package:dart_engine/dart_engine.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:test/test.dart';

void main() {
  late GlyphDatabase db;
  late Router router;

  setUp(() {
    db = GlyphDatabase.memory();
    router = Router()
      ..get('/api/decks', (req) async {
        final decks = await db.getAllDecks();
        return Response.ok(
          jsonEncode(decks.map((d) => {'id': d.id, 'name': d.name}).toList()),
          headers: {'Content-Type': 'application/json'},
        );
      })
      ..post('/api/decks', (req) async {
        final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
        final name = body['name'] as String?;
        if (name == null || name.trim().isEmpty) {
          return Response(400,
              body: jsonEncode({'error': 'name required'}),
              headers: {'Content-Type': 'application/json'});
        }
        final id = await db.createDeck(name);
        final deck = await db.getDeckById(id);
        return Response(201,
            body: jsonEncode({'id': deck!.id, 'name': deck.name}),
            headers: {'Content-Type': 'application/json'});
      });
  });

  tearDown(() async {
    await db.close();
  });

  test('GET /api/decks returns empty list initially', () async {
    final req = Request('GET', Uri.parse('http://localhost/api/decks'));
    final resp = await router.call(req);
    expect(resp.statusCode, 200);
    final body = jsonDecode(await resp.readAsString()) as List;
    expect(body, isEmpty);
  });

  test('POST /api/decks creates a deck', () async {
    final req = Request(
      'POST',
      Uri.parse('http://localhost/api/decks'),
      body: jsonEncode({'name': 'Test Deck'}),
      headers: {'Content-Type': 'application/json'},
    );
    final resp = await router.call(req);
    expect(resp.statusCode, 201);
    final body = jsonDecode(await resp.readAsString()) as Map<String, dynamic>;
    expect(body['name'], 'Test Deck');
    expect(body['id'], greaterThan(0));
  });

  test('POST /api/decks rejects empty name', () async {
    final req = Request(
      'POST',
      Uri.parse('http://localhost/api/decks'),
      body: jsonEncode({'name': '   '}),
      headers: {'Content-Type': 'application/json'},
    );
    final resp = await router.call(req);
    expect(resp.statusCode, 400);
  });
}
