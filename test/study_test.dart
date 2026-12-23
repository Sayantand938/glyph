import 'package:flutter_test/flutter_test.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/app.dart';
import 'helpers/fake_glyph_backend.dart';

void main() {
  testWidgets('study session: reveal, self-grade pass, session completes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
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
        explanation: 'Hola is the common greeting.',
        tags: 'spanish',
      ),
    );

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study now'));
    await tester.pumpAndSettle();

    // Prompt: question, four options, progress, reveal button.
    // Grading buttons stay hidden until the answer is revealed.
    // The reveal runs through a card-flip AnimatedSwitcher.
    expect(find.byType(AnimatedSwitcher), findsOneWidget);
    expect(find.text('How do you say hello?'), findsOneWidget);
    expect(find.text('Hola'), findsOneWidget);
    expect(find.text('Por favor'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
    expect(find.text('Show answer'), findsOneWidget);
    expect(find.text('Pass'), findsNothing);
    expect(find.text('Fail'), findsNothing);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    // Revealed: correct option checked, explanation, grade buttons.
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Hola is the common greeting.'), findsOneWidget);
    expect(find.text('Pass'), findsOneWidget);
    expect(find.text('Fail'), findsOneWidget);

    await tester.tap(find.text('Pass'));
    await tester.pumpAndSettle();

    // The contract was called with the card id and the grade...
    expect(backend.grades, [(1, ReviewGrade.pass)]);
    // ...and the session reports its result.
    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text('1 passed · 0 failed'), findsOneWidget);

    await tester.tap(find.text('Back to deck'));
    await tester.pumpAndSettle();
    expect(find.text('Study now'), findsOneWidget);
  });

  testWidgets('study session: the queue is a snapshot — pass then fail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    await backend.createNote(
      1,
      const NoteInput(
        question: 'First?',
        option1: 'a',
        option2: 'b',
        option3: 'c',
        option4: 'd',
        answer: 2,
        explanation: '',
        tags: '',
      ),
    );
    await backend.createNote(
      1,
      const NoteInput(
        question: 'Second?',
        option1: 'a',
        option2: 'b',
        option3: 'c',
        option4: 'd',
        answer: 3,
        explanation: '',
        tags: '',
      ),
    );

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study now'));
    await tester.pumpAndSettle();

    expect(find.text('First?'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pass'));
    await tester.pumpAndSettle();

    // The second card was in the snapshot — it is next, not re-queued.
    expect(find.text('Second?'), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fail'));
    await tester.pumpAndSettle();

    expect(backend.grades, [(1, ReviewGrade.pass), (2, ReviewGrade.fail)]);
    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text('1 passed · 1 failed'), findsOneWidget);
  });

  testWidgets('study now with nothing due shows the empty state', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Empty');

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empty'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study now'));
    await tester.pumpAndSettle();

    expect(find.text('All caught up'), findsOneWidget);
    expect(find.text('Back to deck'), findsOneWidget);

    await tester.tap(find.text('Back to deck'));
    await tester.pumpAndSettle();
    expect(find.text('Study now'), findsOneWidget);
  });
}
