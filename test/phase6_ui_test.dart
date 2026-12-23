import 'package:flutter_test/flutter_test.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/app.dart';
import 'helpers/fake_glyph_backend.dart';

import 'browse_test.dart' show seedBackend, openBrowse;

Future<void> openSettings(WidgetTester tester, FakeGlyphBackend backend) async {
  await tester.pumpWidget(GlyphApp(backend: backend));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.settings_outlined));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('browse: row menu suspends a card through the contract', (
    tester,
  ) async {
    // Tall surface so both full note cards are built by the lazy list.
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openBrowse(tester, backend);

    // Both cards carry a card-actions menu.
    expect(find.byTooltip('Card actions'), findsNWidgets(2));

    await tester.tap(find.byTooltip('Card actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suspend'));
    await tester.pumpAndSettle();

    expect(backend.suspendedCards[1], true);

    // The menu now offers the inverse action.
    await tester.tap(find.byTooltip('Card actions').first);
    await tester.pumpAndSettle();
    expect(find.text('Unsuspend'), findsOneWidget);

    // Flush the snackbar timer so the test ends clean.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('browse: row menu sets a flag and the badge renders', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openBrowse(tester, backend);

    await tester.tap(find.byTooltip('Card actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flag: Red'));
    await tester.pumpAndSettle();

    expect(backend.cardFlags[1], CardFlag.red);
    // Monochrome badge: the flag's initial, never a hue.
    expect(find.text('R'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('browse: tag filter dropdown narrows the list', (tester) async {
    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openBrowse(tester, backend);

    await tester.tap(find.text('All tags'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('spanish (1)').last);
    await tester.pumpAndSettle();

    expect(find.text('How do you say hello?'), findsOneWidget);
    expect(find.text('How do you say goodbye?'), findsNothing);
  });

  testWidgets('browse: flag filter dropdown narrows the list', (tester) async {
    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await backend.setCardFlag(1, CardFlag.yellow);
    await openBrowse(tester, backend);

    await tester.tap(find.text('All flags'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flag: Yellow').last);
    await tester.pumpAndSettle();

    expect(find.text('How do you say hello?'), findsOneWidget);
    expect(find.text('How do you say goodbye?'), findsNothing);
  });

  testWidgets('browse: select mode bulk-suspends checked rows', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openBrowse(tester, backend);

    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();

    // Bulk bar appears; buttons disabled until a row is checked.
    expect(find.text('Suspend'), findsOneWidget);
    expect(find.text('Unsuspend'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.check_box_outline_blank).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Suspend'));
    await tester.pumpAndSettle();

    expect(backend.suspendedCards[1], true);
    expect(backend.suspendedCards[2], isNot(true));

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('settings: tags are listed with note counts', (tester) async {
    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openSettings(tester, backend);

    expect(find.text('Tags'), findsOneWidget);
    expect(find.text('spanish'), findsOneWidget);
    expect(find.text('basics'), findsOneWidget);
    expect(find.text('french'), findsOneWidget);
    expect(find.text('1 note'), findsNWidgets(3));
  });

  testWidgets('settings: rename tag runs through the contract', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openSettings(tester, backend);

    // Open the row menu for the first tag and pick Rename.
    await tester.tap(find.byTooltip('Tag actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();

    expect(find.text('Rename tag'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'español');
    await tester.tap(find.text('Rename').last);
    await tester.pumpAndSettle();

    expect(backend.tags.any((t) => t.name == 'español'), true);
    expect(find.text('español'), findsOneWidget);
  });

  testWidgets('settings: delete unused removes only unreferenced tags', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    // An orphan tag no note references.
    backend.tags.add((id: 99, name: 'orphan'));
    await openSettings(tester, backend);

    expect(find.text('orphan'), findsOneWidget);

    await tester.tap(find.text('Delete unused'));
    await tester.pumpAndSettle();

    expect(backend.tags.any((t) => t.name == 'orphan'), false);
    expect(backend.tags.any((t) => t.name == 'spanish'), true);
    expect(find.text('1 unused tag(s) deleted'), findsOneWidget);
    expect(find.text('orphan'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('settings: FSRS section shows progress and a locked gate', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await seedBackend(backend);
    await openSettings(tester, backend);

    expect(find.text('FSRS scheduling'), findsOneWidget);
    expect(find.text('0 / 10000 reviews'), findsOneWidget);
    expect(find.text('10000 more reviews to unlock optimization'), findsOneWidget);
    expect(find.text('Active weights (read-only)'), findsOneWidget);

    // Locked: the optimize button is disabled.
    final button = find.widgetWithText(FilledButton, 'Optimize now');
    expect(button, findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
  });

  testWidgets('settings: optimize runs at the threshold and logs the result', (
    tester,
  ) async {
    final backend = FakeGlyphBackend()..optimizationThreshold = 2;
    await seedBackend(backend);
    // Two reviews through the contract — meets the lowered gate.
    await backend.reviewCard(1, ReviewGrade.pass);
    await backend.reviewCard(1, ReviewGrade.fail);
    await openSettings(tester, backend);

    expect(find.text('2 / 2 reviews'), findsOneWidget);
    expect(find.text('Optimization unlocked'), findsOneWidget);

    final button = find.widgetWithText(FilledButton, 'Optimize now');
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(backend.storedWeights, isNotNull);
    expect(backend.storedWeights, hasLength(34));
    expect(find.textContaining('Last run: loss'), findsOneWidget);
    expect(find.textContaining('(2 reviews)'), findsOneWidget);
  });

  testWidgets('study: suspend button drops the card from the queue', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    for (final q in ['First?', 'Second?']) {
      await backend.createNote(
        1,
        NoteInput(
          question: q,
          option1: 'a',
          option2: 'b',
          option3: 'c',
          option4: 'd',
          answer: 1,
          explanation: '',
          tags: '',
        ),
      );
    }

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study now'));
    await tester.pumpAndSettle();

    expect(find.text('First?'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);

    await tester.tap(find.byTooltip('Suspend card'));
    await tester.pumpAndSettle();

    expect(backend.suspendedCards[1], true);
    // The next card slides into the same index.
    expect(find.text('Second?'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);

    // Suspending the last card ends the session as completed.
    await tester.tap(find.byTooltip('Suspend card'));
    await tester.pumpAndSettle();

    expect(backend.suspendedCards[2], true);
    expect(find.text('Session complete'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
