import 'dart:io';

import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:test/test.dart';

void main() {
  group('deck creation', () {
    late GlyphBackend backend;

    setUp(() {
      backend = openGlyphBackendInMemory();
    });

    tearDown(() => backend.close());

    test('creates a deck with a valid name and lists it', () async {
      final deck = await backend.createDeck('  Spanish  ');

      expect(deck.id, greaterThan(0));
      expect(deck.name, 'Spanish'); // trimmed by the backend
      expect(deck.createdAt.isUtc, isTrue);

      final list = await backend.listDecks();
      expect(list.totalItems, 1);
      final summary = list.items.single;
      expect(summary.deck.name, 'Spanish');
      expect(summary.deck.id, deck.id);
      // A fresh deck has no cards yet.
      expect(summary.totalCount, 0);
      expect(summary.newCount, 0);
      expect(summary.dueCount, 0);
    });

    test('refuses a blank name with field "name"', () async {
      await expectLater(
        backend.createDeck('   '),
        throwsA(
          isA<ApiFailure>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.field, 'field', 'name'),
        ),
      );
      expect((await backend.listDecks()).totalItems, 0);
    });

    test('refuses a name over the served limit', () async {
      final tooLong = 'x' * (backend.limits.deckNameMaxLength + 1);
      await expectLater(
        backend.createDeck(tooLong),
        throwsA(
          isA<ApiFailure>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.field, 'field', 'name'),
        ),
      );
    });

    test('accepts a name exactly at the served limit', () async {
      final maxName = 'x' * backend.limits.deckNameMaxLength;
      final deck = await backend.createDeck(maxName);
      expect(deck.name, maxName);
    });

    test('persists across reopen (file-backed)', () async {
      final dir = await Directory.systemTemp.createTemp('glyph_core_test');
      final path = '${dir.path}/glyph.sqlite';
      addTearDown(() => dir.delete(recursive: true));

      final first = openGlyphBackend(path);
      await first.createDeck('Persistent Deck');
      await first.close();

      final second = openGlyphBackend(path);
      addTearDown(second.close);
      final list = await second.listDecks();
      expect(list.totalItems, 1);
      expect(list.items.single.deck.name, 'Persistent Deck');
    });
  });
}
