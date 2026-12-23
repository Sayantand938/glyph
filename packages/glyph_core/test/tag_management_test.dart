import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:test/test.dart';

void main() {
  late GlyphBackend backend;

  setUp(() {
    backend = openGlyphBackendInMemory();
  });

  tearDown(() => backend.close());

  group('createTag', () {
    test('creates a standalone tag with noteCount 0', () async {
      final created = await backend.createTag('  spanish  ');
      expect(created.name, 'spanish');
      expect(created.noteCount, 0);

      final list = await backend.listTags();
      expect(list.items.single.id, created.id);
      expect(list.items.single.name, 'spanish');
      expect(list.items.single.noteCount, 0);
    });

    test('duplicate name (case-insensitive) throws 409', () async {
      await backend.createTag('spanish');
      await expectLater(
        backend.createTag('Spanish'),
        throwsA(
          isA<ApiFailure>()
              .having((f) => f.statusCode, 'statusCode', 409)
              .having((f) => f.field, 'field', 'name'),
        ),
      );
      expect((await backend.listTags()).totalItems, 1);
    });

    test('blank name throws 400', () async {
      await expectLater(
        backend.createTag('   '),
        throwsA(
          isA<ApiFailure>()
              .having((f) => f.statusCode, 'statusCode', 400)
              .having((f) => f.field, 'field', 'name'),
        ),
      );
    });

    test('over-long name throws 400', () async {
      await expectLater(
        backend.createTag('x' * (NoteRules.tagNameMaxLength + 1)),
        throwsA(
          isA<ApiFailure>()
              .having((f) => f.statusCode, 'statusCode', 400)
              .having((f) => f.field, 'field', 'name'),
        ),
      );
    });
  });

  group('deleteTag', () {
    test('removes the tag and its note_links; notes survive', () async {
      final deck = await backend.createDeck('Spanish');
      // Note with only 'spanish' — ends with empty tags.
      await backend.createNote(
        deck.id,
        const NoteInput(
          question: 'Q1?',
          option1: 'a',
          option2: 'b',
          option3: 'c',
          option4: 'd',
          answer: 1,
          explanation: '',
          tags: 'spanish',
        ),
      );
      // Note with 'spanish' + 'basics' — keeps 'basics'.
      await backend.createNote(
        deck.id,
        const NoteInput(
          question: 'Q2?',
          option1: 'a',
          option2: 'b',
          option3: 'c',
          option4: 'd',
          answer: 1,
          explanation: '',
          tags: 'spanish,basics',
        ),
      );

      final spanish = (await backend.listTags())
          .items
          .firstWhere((t) => t.name == 'spanish');
      await backend.deleteTag(spanish.id);

      // The tag is gone from listTags.
      final tagList = await backend.listTags();
      expect(tagList.items.map((t) => t.name), ['basics']);

      // Notes are untouched; their tag strings reflect the removed link.
      final notes = await backend.listNotes(deck.id);
      expect(notes.totalItems, 2);
      expect(notes.items[0].tags, isEmpty);
      expect(notes.items[1].tags, 'basics');
    });

    test('unknown tag id throws 404', () async {
      await expectLater(
        backend.deleteTag(999),
        throwsA(
          isA<ApiFailure>()
              .having((f) => f.statusCode, 'statusCode', 404)
              .having((f) => f.field, 'field', 'tagId'),
        ),
      );
    });
  });
}
