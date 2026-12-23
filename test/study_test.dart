import 'dart:async';

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/app.dart';
import 'helpers/fake_glyph_backend.dart';

/// A fake whose [reviewCard] never completes — simulates a slow or
/// locked database write (a SQLite busy timeout can block for
/// seconds). Used to prove navigation is never gated on in-flight
/// work.
class _HangingReviewBackend extends FakeGlyphBackend {
  final Completer<ReviewResult> reviewCompleter = Completer<ReviewResult>();

  @override
  Future<ReviewResult> reviewCard(int cardId, ReviewGrade grade) =>
      reviewCompleter.future;
}

/// A fake whose [reviewCard] fails with a raw, non-[ApiFailure]
/// error — simulates an unwrapped Drift/SqliteException crossing the
/// contract boundary. Used to prove one failed review can never
/// freeze the screen.
class _ThrowingReviewBackend extends FakeGlyphBackend {
  @override
  Future<ReviewResult> reviewCard(int cardId, ReviewGrade grade) async {
    throw StateError('database is locked');
  }
}

/// A fake serving a different option count than the domain default —
/// proves the frontend reads [Limits.answerOptionCount] from the
/// contract instead of mirroring the number 4.
class _TwoOptionBackend extends FakeGlyphBackend {
  @override
  Limits get limits => const Limits(
        deckNameMaxLength: 80,
        noteFieldMaxLength: 1000,
        noteTagsMaxLength: 200,
        answerOptionCount: 2,
        desiredRetention: 0.9,
        minIntervalDays: 1,
        leechLimit: 8,
      );
}

void main() {
  testWidgets('study session: answer correct, feedback, session completes', (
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

    // Prompt: question, four tappable options, progress. No reveal
    // button, no flip switcher, no grade buttons — the options
    // themselves take the answer.
    expect(find.byType(AnimatedSwitcher), findsNothing);
    expect(find.text('How do you say hello?'), findsOneWidget);
    expect(find.text('Hola'), findsOneWidget);
    expect(find.text('Por favor'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
    expect(find.text('Show answer'), findsNothing);
    expect(find.text('Pass'), findsNothing);
    expect(find.text('Fail'), findsNothing);

    // Pressing the correct option submits the answer: straight to
    // feedback, graded Pass by the backend.
    await tester.tap(find.text('Hola'));
    await tester.pumpAndSettle();

    expect(backend.grades, [(1, ReviewGrade.pass)]);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
    expect(find.text('Hola is the common greeting.'), findsOneWidget);
    expect(find.text('See results'), findsOneWidget);

    await tester.tap(find.text('See results'));
    await tester.pumpAndSettle();

    // The session reports its result.
    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text('1 passed · 0 failed'), findsOneWidget);

    await tester.tap(find.text('Back to deck'));
    await tester.pumpAndSettle();
    expect(find.text('Study now'), findsOneWidget);
  });

  testWidgets('study session: keyboard 1-4 answers, Enter advances', (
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

    // Key 1 picks option 1 — wrong (the answer is 2): graded Fail,
    // the pick is crossed and the correct option is checked.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pumpAndSettle();

    expect(backend.grades, [(1, ReviewGrade.fail)]);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    // Enter advances to the next card in the snapshot.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.text('Second?'), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);

    // Tapping the correct option (3) grades Pass.
    await tester.tap(find.text('c'));
    await tester.pumpAndSettle();

    expect(backend.grades, [(1, ReviewGrade.fail), (2, ReviewGrade.pass)]);
    expect(find.text('See results'), findsOneWidget);

    await tester.tap(find.text('See results'));
    await tester.pumpAndSettle();

    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text('1 passed · 1 failed'), findsOneWidget);
  });

  testWidgets('back button works while a review is still in flight', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = _HangingReviewBackend();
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
    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study now'));
    await tester.pumpAndSettle();

    // Answer — the review hangs in flight (slow/locked DB write).
    await tester.tap(find.text('Hola'));
    await tester.pump();

    // Navigation must never be gated on in-flight work.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Study now'), findsOneWidget);

    // Release the hanging review so nothing dangles past the test;
    // the popped screen is unmounted, so the continuation is a no-op.
    backend.reviewCompleter.completeError(StateError('released'));
    await tester.pump();
  });

  testWidgets('a raw backend error does not freeze the study screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Record uncaught async errors instead of failing on them — the
    // test asserts the UI symptom (frozen screen), not the error.
    final uncaught = <Object>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) => uncaught.add(details.exception);
    addTearDown(() => FlutterError.onError = previousOnError);

    final backend = _ThrowingReviewBackend();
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
    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study now'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hola'));
    await tester.pumpAndSettle();

    // The failed review must not leave the screen frozen: the back
    // button still navigates away.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Study now'), findsOneWidget);
    // And the error was handled inside the screen, never escaping.
    expect(uncaught, isEmpty);
  });

  testWidgets('study screen obeys the option count the backend serves', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = _TwoOptionBackend();
    await backend.createDeck('Spanish');
    await backend.createNote(
      1,
      const NoteInput(
        question: 'True or false?',
        option1: 'True',
        option2: 'False',
        option3: 'unused',
        option4: 'unused',
        answer: 1,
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

    // Only the backend-served count of options renders — the frontend
    // never mirrors the domain default of 4.
    expect(find.text('True'), findsOneWidget);
    expect(find.text('False'), findsOneWidget);
    expect(find.text('unused'), findsNothing);

    // Keys beyond the served count do not answer.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pumpAndSettle();
    expect(backend.grades, isEmpty);

    // A key within the count answers normally.
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pumpAndSettle();
    expect(backend.grades, [(1, ReviewGrade.fail)]);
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
