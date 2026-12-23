import 'dart:io';

import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:test/test.dart';

/// Deck settings contract tests against the real Drift backend:
/// rename validation and delete cascade.
void main() {
  late Directory dir;
  late GlyphBackend backend;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('glyph_deck_settings');
    backend = openGlyphBackend('${dir.path}/test.sqlite');
  });

  tearDown(() async {
    await backend.close();
    await dir.delete(recursive: true);
  });

  NoteInput input(String question, {String tags = 'a, b'}) => NoteInput(
        question: question,
        option1: '1',
        option2: '2',
        option3: '3',
        option4: '4',
        answer: 1,
        explanation: '',
        tags: tags,
      );

  test('rename: normalizes, persists, and refuses duplicates', () async {
    final deck = await backend.createDeck('Spanish');
    await backend.createDeck('French');

    final renamed = await backend.renameDeck(deck.id, '  Español  ');
    expect(renamed.name, 'Español');
    expect((await backend.getDeck(deck.id)).deck.name, 'Español');

    // Duplicate name (another deck) — 409.
    expect(
      () => backend.renameDeck(deck.id, 'French'),
      throwsA(
        isA<ApiFailure>()
            .having((f) => f.statusCode, 'status', 409)
            .having((f) => f.field, 'field', 'name'),
      ),
    );

    // Blank name — 400.
    expect(
      () => backend.renameDeck(deck.id, '   '),
      throwsA(
        isA<ApiFailure>()
            .having((f) => f.statusCode, 'status', 400)
            .having((f) => f.field, 'field', 'name'),
      ),
    );

    // Unknown deck — 404.
    expect(
      () => backend.renameDeck(999, 'Nope'),
      throwsA(
        isA<ApiFailure>().having((f) => f.statusCode, 'status', 404),
      ),
    );

    // Renaming to the SAME name is allowed (no self-duplicate).
    final same = await backend.renameDeck(deck.id, 'Español');
    expect(same.name, 'Español');
  });

  test('delete: cascades notes, cards, tag links, and review log', () async {
    final deck = await backend.createDeck('Spanish');
    final other = await backend.createDeck('French');
    await backend.createNote(deck.id, input('Q1?', tags: 'shared, solo'));
    await backend.createNote(deck.id, input('Q2?', tags: 'shared'));
    await backend.createNote(other.id, input('Q3?', tags: 'shared'));

    // Review one card so review_log has rows for the deck.
    final due = await backend.listDueCards(deck.id);
    await backend.reviewCard(due.items.first.card.id, ReviewGrade.pass);
    expect(await backend.getReviewCount(), 1);

    await backend.deleteDeck(deck.id);

    // Deck and its data are gone.
    expect(
      () => backend.getDeck(deck.id),
      throwsA(
        isA<ApiFailure>().having((f) => f.statusCode, 'status', 404),
      ),
    );
    expect((await backend.listDecks()).items.map((d) => d.deck.id), [other.id]);
    expect(await backend.getReviewCount(), 0);

    // The other deck is untouched.
    final otherNotes = await backend.listNotes(other.id);
    expect(otherNotes.items, hasLength(1));

    // Browse no longer returns the deleted deck's notes.
    final browse = await backend.searchNotes('');
    expect(browse.items.map((b) => b.note.question), ['Q3?']);

    // Tags survive the delete (deleteUnusedTags cleans orphans).
    final tags = await backend.listTags();
    expect(tags.items.map((t) => t.name).toSet(), contains('shared'));
    // 'solo' is now orphaned — deleteUnusedTags removes exactly it.
    final deleted = await backend.deleteUnusedTags();
    expect(deleted, 1);
    final afterTags = await backend.listTags();
    expect(afterTags.items.map((t) => t.name), ['shared']);
  });

  test('delete: unknown deck throws 404', () async {
    expect(
      () => backend.deleteDeck(999),
      throwsA(
        isA<ApiFailure>().having((f) => f.statusCode, 'status', 404),
      ),
    );
  });
}
