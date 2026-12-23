import 'package:flutter_test/flutter_test.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/app.dart';
import 'package:glyph/ui/components/app_input.dart';

import 'helpers/fake_glyph_backend.dart';

Future<void> seedBackend(FakeGlyphBackend backend) async {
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
}

/// Pumps the app and opens Browse through the Spanish deck's info
/// screen ("Browse cards"), then clears the deck-name preset so notes
/// across all decks are listed. Requires a 'Spanish' deck to exist.
Future<void> openBrowse(WidgetTester tester, FakeGlyphBackend backend) async {
  await tester.pumpWidget(GlyphApp(backend: backend));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Spanish'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Browse cards'));
  await tester.pumpAndSettle();
  // Clear the deck-name preset to list notes across all decks.
  await tester.enterText(find.byType(AppInput), '');
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('empty library shows the empty state', (tester) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    await openBrowse(tester, backend);

    expect(find.text('No notes yet'), findsOneWidget);
    expect(
      find.text('Notes you add to any deck will show up here.'),
      findsOneWidget,
    );
  });

  testWidgets('lists all notes across decks with deck names', (tester) async {
    // Tall surface: full note cards are big and the list builds
    // lazily — both cards must be inside the viewport.
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openBrowse(tester, backend);

    expect(find.text('How do you say hello?'), findsOneWidget);
    expect(find.text('How do you say goodbye?'), findsOneWidget);
    // Meta line: deck name (exact match — hint text also contains "French").
    expect(find.text('Spanish'), findsOneWidget);
    expect(find.text('French'), findsOneWidget);
  });

  testWidgets('search filters notes and shows a no-results state', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openBrowse(tester, backend);

    await tester.enterText(find.byType(AppInput), 'goodbye');
    // Let the 300ms debounce fire, then the search future complete.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('How do you say goodbye?'), findsOneWidget);
    expect(find.text('How do you say hello?'), findsNothing);

    await tester.enterText(find.byType(AppInput), 'klingon');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('No results'), findsOneWidget);
    expect(
      find.text('No notes match the current query.'),
      findsOneWidget,
    );
  });

  testWidgets('reopening browse reloads fresh results', (tester) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    await openBrowse(tester, backend);
    expect(find.text('No notes yet'), findsOneWidget);

    // A note is created while browse is closed (from the deck screen
    // in real use). Reopening browse — a fresh pushed route — loads
    // current data.
    await backend.createNote(
      1,
      const NoteInput(
        question: 'How do you say hello?',
        option1: 'Hola',
        option2: 'Adios',
        option3: 'Gracias',
        option4: 'Por favor',
        answer: 1,
        explanation: '',
        tags: '',
      ),
    );
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse cards'));
    await tester.pumpAndSettle();
    // Clear the deck-name preset so the note is listed.
    await tester.enterText(find.byType(AppInput), '');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('How do you say hello?'), findsOneWidget);
  });

  testWidgets('backend failure shows an error state that retries', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    await openBrowse(tester, backend);

    // The backend starts failing; the next search surfaces the error.
    backend.failureToThrow = const ApiFailure(500, 'database is locked');
    await tester.enterText(find.byType(AppInput), 'hello');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Could not load notes'), findsOneWidget);
    expect(find.text('database is locked'), findsOneWidget);

    // Retry recovers once the failure clears.
    backend.failureToThrow = null;
    await backend.createNote(
      1,
      const NoteInput(
        question: 'How do you say hello?',
        option1: 'Hola',
        option2: 'Adios',
        option3: 'Gracias',
        option4: 'Por favor',
        answer: 1,
        explanation: '',
        tags: '',
      ),
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('How do you say hello?'), findsOneWidget);
  });
  testWidgets('results render as full note cards', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openBrowse(tester, backend);

    // Card 1 renders the whole note: deck name, question, options
    // with the correct one marked, explanation, tags.
    expect(find.text('Spanish'), findsOneWidget);
    expect(find.text('How do you say hello?'), findsOneWidget);
    expect(find.text('Hola'), findsOneWidget);
    expect(find.text('Adios'), findsOneWidget);
    expect(find.text('Common greeting'), findsOneWidget);
    expect(find.text('spanish,basics'), findsOneWidget);
    // Both seeded notes mark option 1 correct.
    expect(find.byIcon(Icons.check), findsNWidgets(2));
    // Only card 1 has an explanation; both carry tags.
    expect(find.text('Explanation'), findsOneWidget);
    expect(find.text('Tags'), findsNWidgets(2));
    // Each card header carries the kebab action menu.
    expect(find.byTooltip('Card actions'), findsNWidgets(2));
  });

  testWidgets('kebab menu edits a note through the contract', (tester) async {
    // Tall enough that the whole editor form fits without scrolling.
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openBrowse(tester, backend);

    await tester.tap(find.byTooltip('Card actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit note'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'How do you say hi?');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(backend.notes.first.question, 'How do you say hi?');
    expect(find.text('Note updated'), findsOneWidget);
    expect(find.text('How do you say hi?'), findsOneWidget);

    // Flush the snackbar timer so the test ends clean.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('kebab menu deletes a note after confirmation', (tester) async {
    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openBrowse(tester, backend);

    await tester.tap(find.byTooltip('Card actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    // Confirmation dialog; cancel keeps the note.
    expect(find.text('Delete note?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(backend.notes, hasLength(2));

    // Confirm deletes through the contract and reloads the list.
    await tester.tap(find.byTooltip('Card actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(backend.notes, hasLength(1));
    expect(find.text('How do you say hello?'), findsNothing);
    expect(find.text('How do you say goodbye?'), findsOneWidget);
    expect(find.text('Note deleted'), findsOneWidget);

    // Flush the snackbar timer so the test ends clean.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
