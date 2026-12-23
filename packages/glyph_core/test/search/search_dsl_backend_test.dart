import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:test/test.dart';

/// Backend-level DSL tests: the query language must execute behind
/// the contract (GlyphBackend.searchNotes), not in the frontend.
/// These run against the real Drift backend in memory.
void main() {
  late GlyphBackend backend;

  setUp(() async {
    backend = openGlyphBackendInMemory();
    await backend.createDeck('Spanish');
    await backend.createDeck('French');
    await backend.createNote(
      1,
      const NoteInput(
        question: 'How do you say hello?',
        option1: 'Hola',
        option2: 'Adios',
        option3: 'Gracias',
        option4: 'Por favor',
        answer: 1,
        explanation: 'Common greeting',
        tags: 'spanish,basics',
      ),
    );
    await backend.createNote(
      2,
      const NoteInput(
        question: 'How do you say goodbye?',
        option1: 'Au revoir',
        option2: 'Bonjour',
        option3: 'Merci',
        option4: 'Salut',
        answer: 1,
        explanation: '',
        tags: 'french',
      ),
    );
  });

  tearDown(() => backend.close());

  Future<List<String>> questions(String query) async {
    final list = await backend.searchNotes(query);
    return [for (final b in list.items) b.note.question];
  }

  test('blank query returns every note', () async {
    expect(await questions(''), hasLength(2));
    expect(await questions('   '), hasLength(2));
  });

  test('free text matches question, tags and deck name', () async {
    expect(await questions('hello'), ['How do you say hello?']);
    // Tag match (superset of the old token search).
    expect(await questions('basics'), ['How do you say hello?']);
    // Deck name match.
    expect(await questions('french'), ['How do you say goodbye?']);
    expect(await questions('klingon'), isEmpty);
  });

  test('tag: and deck: filters execute backend-side', () async {
    expect(await questions('tag:spanish'), ['How do you say hello?']);
    expect(await questions('tag:french'), ['How do you say goodbye?']);
    expect(await questions('deck:Spanish'), ['How do you say hello?']);
    expect(await questions('deck:Spanish tag:basics'),
        ['How do you say hello?']);
    expect(await questions('deck:Spanish tag:french'), isEmpty);
  });

  test('flag: and is: filters execute backend-side', () async {
    await backend.setCardFlag(1, CardFlag.red);
    await backend.setCardSuspended(2, true);

    expect(await questions('flag:red'), ['How do you say hello?']);
    expect(await questions('is:flagged'), ['How do you say hello?']);
    expect(await questions('is:suspended'), ['How do you say goodbye?']);
    // Both cards are new (never reviewed).
    expect(await questions('is:new'), hasLength(2));
    // Suspended cards leave the due list.
    expect(await questions('is:due'), ['How do you say hello?']);
  });

  test('is:new stops matching once a card is reviewed', () async {
    await backend.reviewCard(1, ReviewGrade.pass);
    expect(await questions('is:new'), ['How do you say goodbye?']);
  });

  test('OR, NOT and parentheses compose', () async {
    expect(
      await questions('tag:spanish OR tag:french'),
      hasLength(2),
    );
    expect(
      await questions('(tag:spanish OR tag:french) -tag:basics'),
      ['How do you say goodbye?'],
    );
    expect(
      await questions('(deck:Spanish OR deck:French) is:new'),
      hasLength(2),
    );
    expect(await questions('NOT tag:spanish'), ['How do you say goodbye?']);
  });

  test('quoted phrase matches exact substring', () async {
    expect(await questions('"say hello"'), ['How do you say hello?']);
    expect(await questions('"hello say"'), isEmpty);
  });

  test('parse errors surface as ApiFailure 400 with position', () async {
    await expectLater(
      backend.searchNotes('is:onfire'),
      throwsA(
        isA<ApiFailure>()
            .having((f) => f.statusCode, 'statusCode', 400)
            .having(
              (f) => f.message,
              'message',
              contains('Unknown is value'),
            ),
      ),
    );
    await expectLater(
      backend.searchNotes('tag:'),
      throwsA(isA<ApiFailure>().having((f) => f.statusCode, 'status', 400)),
    );
    await expectLater(
      backend.searchNotes('(tag:spanish'),
      throwsA(isA<ApiFailure>().having((f) => f.statusCode, 'status', 400)),
    );
  });

  test('tag and flag convenience params AND with the query', () async {
    await backend.setCardFlag(1, CardFlag.red);
    final byTag = await backend.searchNotes('', tag: 'spanish');
    expect(byTag.items.map((b) => b.note.id), [1]);
    final byFlag = await backend.searchNotes('', flag: CardFlag.red);
    expect(byFlag.items.map((b) => b.note.id), [1]);
    // ANDed with the DSL query.
    final both = await backend.searchNotes('tag:french', tag: 'spanish');
    expect(both.items, isEmpty);
  });
}
