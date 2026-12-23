import 'package:glyph_core/glyph_core.dart';
import 'package:glyph_core/glyph_core_infra.dart';
import 'package:test/test.dart';

/// Stub backend: only the members under test are overridden; everything
/// else falls through to noSuchMethod.
class _StubBackend implements GlyphBackend {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Limits get limits => const Limits(
        deckNameMaxLength: 80,
        noteFieldMaxLength: 1000,
        noteTagsMaxLength: 200,
        answerOptionCount: 4,
        desiredRetention: 0.9,
        minIntervalDays: 1,
        leechLimit: 8,
      );

  @override
  Future<Deck> createDeck(String name) async {
    throw StateError('database is locked');
  }

  @override
  Future<DeckList> listDecks() async {
    throw const ApiFailure(409, 'conflict', field: 'name');
  }

  @override
  Future<int> getReviewCount() async => 42;
}

void main() {
  group('ContractGuardBackend', () {
    late ContractGuardBackend guard;

    setUp(() {
      guard = ContractGuardBackend(_StubBackend());
    });

    test('converts a raw exception into a 500 ApiFailure with the cause', () async {
      try {
        await guard.createDeck('x');
        fail('expected ApiFailure');
      } on ApiFailure catch (f) {
        expect(f.statusCode, 500);
        expect(f.message, 'Internal backend error. Please try again.');
        expect(f.cause, isA<StateError>());
      }
    });

    test('passes an ApiFailure through untouched', () async {
      try {
        await guard.listDecks();
        fail('expected ApiFailure');
      } on ApiFailure catch (f) {
        expect(f.statusCode, 409);
        expect(f.message, 'conflict');
        expect(f.field, 'name');
        expect(f.cause, isNull);
      }
    });

    test('passes results through untouched', () async {
      expect(await guard.getReviewCount(), 42);
    });

    test('delegates limits', () {
      expect(guard.limits.answerOptionCount, 4);
    });

    test('the openers wrap every backend in the guard', () {
      expect(openGlyphBackendInMemory(), isA<ContractGuardBackend>());
    });
  });
}
