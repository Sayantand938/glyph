import 'package:flutter_test/flutter_test.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/app.dart';
import 'helpers/fake_glyph_backend.dart';

void main() {
  testWidgets('tapping a deck opens the deck info menu', (tester) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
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

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    expect(find.text('Spanish'), findsOneWidget);

    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();

    // Deck info: topbar, actions, and grouped stats — no notes list.
    expect(find.text('Spanish'), findsOneWidget);
    expect(find.text('Study now'), findsOneWidget);
    expect(find.text('Add note'), findsOneWidget);
    expect(find.text('Browse cards'), findsOneWidget);
    expect(find.text('Rename deck'), findsOneWidget);
    expect(find.text('Delete deck'), findsOneWidget);
    expect(find.text('CARD STATES'), findsOneWidget);
    expect(find.text('Total notes / cards'), findsOneWidget);
    expect(find.text('Due today'), findsOneWidget);
    // Notes are not listed on this screen anymore.
    expect(find.text('How do you say hello?'), findsNothing);

    // Study now opens the study session snapshot.
    await tester.tap(find.text('Study now'));
    await tester.pumpAndSettle();
    expect(find.text('How do you say hello?'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);

    // Back returns to the deck info screen.
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Study now'), findsOneWidget);
  });

  testWidgets('browsing from deck info edits a note through the contract', (
    tester,
  ) async {
    // 800dp wide with a tall surface: the full note card is listed.
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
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

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse cards'));
    await tester.pumpAndSettle();

    // Browse opens preset to the deck name; the note is listed.
    expect(find.text('How do you say hello?'), findsOneWidget);

    // Kebab menu → Edit → editor in edit mode.
    await tester.tap(find.byTooltip('Card actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit note'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    final questionField = tester.widget<TextField>(find.byType(TextField).at(0));
    expect(questionField.controller?.text, 'How do you say hello?');

    // Edit the question and save — goes through updateNote.
    await tester.enterText(
      find.byType(TextField).at(0),
      'How do you say good morning?',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(backend.notes.single.question, 'How do you say good morning?');
    expect(find.text('Note updated'), findsOneWidget);
    expect(find.text('How do you say good morning?'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('add note from deck info goes through the contract', (
    tester,
  ) async {
    // Tall surface so the whole strict-schema form fits on the editor
    // screen without scrolling.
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

    // The add-note flow is a pushed screen now: home and the deck info
    // menu are offstage, so only the editor's title and fields are
    // findable.
    expect(find.text('Add note'), findsOneWidget);

    // The editor hosts the strict schema: 7 text fields (question,
    // 4 options, explanation, tags) + the answer picker.
    expect(find.byType(TextField), findsNWidgets(7));

    await tester.enterText(
        find.byType(TextField).at(0), 'How do you say hello?');
    await tester.enterText(find.byType(TextField).at(1), 'Hola');
    await tester.enterText(find.byType(TextField).at(2), 'Adios');
    await tester.enterText(find.byType(TextField).at(3), 'Gracias');
    await tester.enterText(find.byType(TextField).at(4), 'Por favor');
    await tester.enterText(find.byType(TextField).at(5), 'Common greeting');
    await tester.enterText(find.byType(TextField).at(6), 'spanish,basics');

    // Pick option 3 as the correct answer.
    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    // The contract was called with the strict note shape...
    expect(backend.notes.length, 1);
    final note = backend.notes.single;
    expect(note.deckId, 1);
    expect(note.question, 'How do you say hello?');
    expect(note.option1, 'Hola');
    expect(note.option4, 'Por favor');
    expect(note.answer, 3);
    expect(note.explanation, 'Common greeting');
    expect(note.tags, 'spanish,basics');

    // ...the editor popped back to the menu and success was confirmed.
    expect(find.text('Study now'), findsOneWidget);
    expect(find.text('Note added'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('note editor: cancel creates nothing and returns to the menu', (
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

    expect(find.byType(TextField), findsNWidgets(7));

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(backend.notes, isEmpty);
    expect(find.text('Study now'), findsOneWidget); // back on the menu
    expect(find.text('Note added'), findsNothing);
  });

}
