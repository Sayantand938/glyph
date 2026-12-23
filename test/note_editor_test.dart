import 'package:flutter_test/flutter_test.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/app.dart';
import 'helpers/fake_glyph_backend.dart';

void main() {
  testWidgets('editor preview toggle renders rich content live', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add note'));
    await tester.pumpAndSettle();

    // Type markdown + inline math into the question field.
    await tester.enterText(
      find.byType(TextField).at(0),
      r'What is **2+2** and $E=mc^2$?',
    );
    await tester.enterText(find.byType(TextField).at(1), 'Four');

    // Toggle to preview — the markdown renders, not the raw source.
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsOneWidget); // toggle flips label
    expect(find.textContaining('What is'), findsOneWidget);
    expect(find.textContaining('2+2'), findsOneWidget);
    expect(find.textContaining('Four'), findsOneWidget);
    // The raw markdown source is not shown as plain text anymore.
    expect(find.text(r'What is **2+2** and $E=mc^2$?'), findsNothing);

    // Back to edit mode keeps the entered text.
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    final questionField = tester.widget<TextField>(find.byType(TextField).at(0));
    expect(questionField.controller?.text, r'What is **2+2** and $E=mc^2$?');
  });

  testWidgets('all-caught-up study state shows the next due date', (
    tester,
  ) async {
    final backend = FakeGlyphBackend()
      ..nextDueAtOverride = DateTime.utc(2026, 12, 23, 9, 30);
    await backend.createDeck('Empty');

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empty'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study now'));
    await tester.pumpAndSettle();

    expect(find.text('All caught up'), findsOneWidget);
    expect(find.textContaining('Next review:'), findsOneWidget);
  });

  testWidgets('tags: picking a second dropdown tag keeps the first', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    // Seed existing tags so the dropdown has suggestions.
    await backend.createNote(
      1,
      const NoteInput(
        question: 'Q1',
        option1: 'a',
        option2: 'b',
        option3: 'c',
        option4: 'd',
        answer: 1,
        explanation: '',
        tags: 'algorithms',
      ),
    );
    await backend.createNote(
      1,
      const NoteInput(
        question: 'Q2',
        option1: 'a',
        option2: 'b',
        option3: 'c',
        option4: 'd',
        answer: 1,
        explanation: '',
        tags: 'basics',
      ),
    );

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add note'));
    await tester.pumpAndSettle();

    final tagsField = find.byType(TextField).at(6);

    // Pick the first tag from the dropdown.
    await tester.enterText(tagsField, 'alg');
    await tester.pumpAndSettle();
    await tester.tap(find.text('algorithms'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(tagsField).controller!.text,
      'algorithms',
    );

    // Type a comma + a second fragment and pick from the dropdown —
    // the first tag must survive (regression: RawAutocomplete writes
    // the bare option into the field before onSelected runs, wiping
    // the comma prefix).
    await tester.enterText(tagsField, 'algorithms, ba');
    await tester.pumpAndSettle();
    await tester.tap(find.text('basics'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(tagsField).controller!.text,
      'algorithms, basics',
    );
  });
}
