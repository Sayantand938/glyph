import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:glyph/app.dart';
import 'package:glyph/shared/media/media_store.dart';
import 'helpers/fake_glyph_backend.dart';

/// A media store rooted in a temp directory that does not exist — the
/// bootstrap's orphan cleanup no-ops on a missing directory, so tests
/// never touch the real filesystem.
final _testMediaStore = MediaStore(
  Directory('${Directory.systemTemp.path}/glyph-test-media-missing'),
);

void main() {
  testWidgets('successful opener goes straight to the app', (tester) async {
    await tester.pumpWidget(
      GlyphBootstrapApp(
        openBackend: () async => FakeGlyphBackend(),
        mediaStore: _testMediaStore,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Glyph'), findsOneWidget);
    expect(find.text('No decks yet'), findsOneWidget);
  });

  testWidgets('failing opener shows an error screen, not a crash', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      GlyphBootstrapApp(
        openBackend: () async {
          attempts++;
          throw StateError('disk full');
        },
        mediaStore: _testMediaStore,
      ),
    );
    await tester.pumpAndSettle();

    expect(attempts, 1);
    expect(find.text('Could not open Glyph'), findsOneWidget);
    expect(find.textContaining('disk full'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('retry after a failure opens the app', (tester) async {
    var attempts = 0;
    final backend = FakeGlyphBackend();
    await tester.pumpWidget(
      GlyphBootstrapApp(
        openBackend: () async {
          attempts++;
          if (attempts == 1) throw StateError('disk full');
          return backend;
        },
        mediaStore: _testMediaStore,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not open Glyph'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Glyph'), findsOneWidget);
    expect(find.text('No decks yet'), findsOneWidget);
  });
}
