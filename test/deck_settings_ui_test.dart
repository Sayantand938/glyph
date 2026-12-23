import 'package:flutter_test/flutter_test.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/app.dart';
import 'helpers/fake_glyph_backend.dart';

void main() {
  Future<FakeGlyphBackend> seeded() async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    await backend.createNote(
      1,
      const NoteInput(
        question: 'Q?',
        option1: 'a',
        option2: 'b',
        option3: 'c',
        option4: 'd',
        answer: 1,
        explanation: '',
        tags: 'x',
      ),
    );
    return backend;
  }

  testWidgets('deck settings: rename updates the header and backend', (
    tester,
  ) async {
    final backend = await seeded();
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Deck settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Rename deck'));
    await tester.pumpAndSettle();

    // The dialog title, scoped — the actions column also has a
    // 'Rename deck' button behind the dialog.
    expect(
      find.widgetWithText(AlertDialog, 'Rename deck'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'Español');
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await tester.pumpAndSettle();

    expect(backend.decks.single.name, 'Español');
    expect(find.text('Español'), findsOneWidget);

    // Flush any snackbar timer.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('deck settings: rename refusal shows the message', (
    tester,
  ) async {
    final backend = await seeded();
    await backend.createDeck('French');
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Deck settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Rename deck'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'French');
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await tester.pumpAndSettle();

    expect(backend.decks.first.name, 'Spanish');
    expect(
      find.text('A deck named "French" already exists'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('deck settings: delete confirms, cascades, and pops home', (
    tester,
  ) async {
    final backend = await seeded();
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Deck settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Delete deck'));
    await tester.pumpAndSettle();

    // Confirmation dialog describes the cascade.
    expect(find.text('Delete deck?'), findsOneWidget);
    expect(find.textContaining('permanently deleted'), findsOneWidget);

    // Cancel keeps the deck.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(backend.decks, hasLength(1));

    // Confirm deletes and returns home.
    await tester.tap(find.byTooltip('Deck settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Delete deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(backend.decks, isEmpty);
    expect(backend.notes, isEmpty);
    expect(find.text('No decks yet'), findsOneWidget);
  });
}
