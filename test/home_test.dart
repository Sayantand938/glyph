import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/app.dart';
import 'package:glyph/features/home/widgets/deck_card.dart';
import 'package:glyph/shared/widgets/grid_background.dart';
import 'helpers/fake_glyph_backend.dart';

void main() {
  testWidgets(
    'wide layout: icon-only add button matches search height, no FAB',
    (tester) async {
      // Default test surface is 800x600, which is >= the 600dp breakpoint.
      await tester.pumpWidget(GlyphApp(backend: FakeGlyphBackend()));
      await tester.pumpAndSettle();

      expect(find.text('Glyph'), findsOneWidget);
      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('No decks yet'), findsOneWidget);
      expect(find.text('Create deck'), findsOneWidget);
      expect(find.byType(GridBackground), findsOneWidget);

      // Icon-only inline add button, no label, no FAB.
      expect(find.byTooltip('Add'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('Add'), findsNothing);

      // The add button is exactly as tall as the search box (52px),
      // and both follow the toolbar comp: 2px ink border, solid 5px
      // hard shadow on the search box, gray-tone shadow on
      // the add button.
      final searchBox = tester.getSize(
        find.byKey(const Key('deck-search-box')),
      );
      final addButton = tester.getSize(
        find.byKey(const Key('deck-add-button')),
      );
      expect(searchBox.height, 52);
      expect(addButton.height, searchBox.height);

      final searchDecoration =
          (tester.widget<Container>(
                    find.byKey(const Key('deck-search-box')),
                  ).decoration
              as BoxDecoration);
      final searchBorder = searchDecoration.border! as Border;
      expect(searchBorder.top.width, 2);
      expect(
        searchDecoration.boxShadow?.single.offset,
        const Offset(5, 5),
      );

      final shadowDecoration =
          (tester.widget<Container>(
                    find.byKey(const Key('deck-add-shadow')),
                  ).decoration
              as BoxDecoration);
      // Gray-tone shadow: a solid translucent-ink box, no outline.
      final shadowContext =
          tester.element(find.byKey(const Key('deck-add-shadow')));
      final ink = Theme.of(shadowContext).colorScheme.onSurface;
      expect(shadowDecoration.color, ink.withValues(alpha: 0.5));
      expect(shadowDecoration.border, isNull);
      expect(shadowDecoration.boxShadow, isNull);

      // Neo-brutalist hard shadows on the empty state card and its
      // action button (the search box shadow is asserted above).
      final shadowed = tester
          .widgetList<Container>(find.byType(Container))
          .where(
            (c) =>
                (c.decoration as BoxDecoration?)?.boxShadow?.isNotEmpty ??
                false,
          )
          .length;
      expect(shadowed, greaterThanOrEqualTo(2));
    },
  );

  testWidgets('wide (desktop/web) layout renders content centered', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(GlyphApp(backend: FakeGlyphBackend()));
    await tester.pumpAndSettle();

    expect(find.text('Glyph'), findsOneWidget);
    expect(find.byTooltip('Add'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('No decks yet'), findsOneWidget);

    // Content is constrained to the centered max-width column.
    final box = tester
        .widgetList<ConstrainedBox>(find.byType(ConstrainedBox))
        .firstWhere((c) => c.constraints.maxWidth == 840);
    expect(tester.getSize(find.byWidget(box)).width, lessThanOrEqualTo(840));
  });

  testWidgets('compact (phone) layout: add button, no inline button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(GlyphApp(backend: FakeGlyphBackend()));
    await tester.pumpAndSettle();

    expect(find.text('Glyph'), findsOneWidget);
    expect(find.text('No decks yet'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    // Two FilledButtons: the empty state's 'Create deck' action and
    // the compact-layout 'Add' button (AppButton wraps FilledButton).
    expect(find.byType(FilledButton), findsNWidgets(2));
    expect(find.text('Create deck'), findsOneWidget);

    final scaffold = tester.getSize(find.byType(Scaffold).first);
    expect(scaffold.width, 360);
  });

  testWidgets('settings screen switches theme mode and returns home', (
    tester,
  ) async {
    await tester.pumpWidget(GlyphApp(backend: FakeGlyphBackend()));
    await tester.pumpAndSettle();

    // Open settings via the header gear.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.byType(SegmentedButton<ThemeMode>), findsOneWidget);

    // Theme switcher segments are 64px tall.
    final switcherHeight = tester
        .getSize(find.byType(SegmentedButton<ThemeMode>))
        .height;
    expect(switcherHeight, 64);

    // Default test surface is wide, so segments show text labels.
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);

    // Back returns home.
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('No decks yet'), findsOneWidget);
  });

  testWidgets('wide: add button opens add-deck dialog', (tester) async {
    await tester.pumpWidget(GlyphApp(backend: FakeGlyphBackend()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Add deck'), findsOneWidget);
    expect(find.text('Deck name'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    // Search field + deck name field.
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Add deck'), findsNothing);
  });

  testWidgets('compact: add button opens add-deck bottom sheet', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(GlyphApp(backend: FakeGlyphBackend()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Add deck'), findsOneWidget);
    expect(find.text('Deck name'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    // Scope to the bottom sheet — the compact 'Add' button behind it
    // also has text 'Add'.
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Add')),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Add deck'), findsNothing);
  });

  testWidgets('wide: creating a deck goes through the backend contract', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'My Deck');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    // The contract was called with the entered name...
    expect(backend.createdNames, ['My Deck']);
    // ...the dialog closed...
    expect(find.text('Add deck'), findsNothing);
    // ...and success was confirmed.
    expect(find.text('Deck "My Deck" created'), findsOneWidget);

    // Flush the snackbar timer so the test ends clean.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('wide: backend refusal shows as form error, dialog stays open', (
    tester,
  ) async {
    final backend = FakeGlyphBackend()
      ..failureToThrow = const ApiFailure(
        400,
        'Deck name is required',
        field: 'name',
      );
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(backend.createdNames, isEmpty);
    expect(find.text('Deck name is required'), findsOneWidget);
    expect(find.text('Add deck'), findsOneWidget); // still open
  });

  testWidgets('creating a deck shows it in the home table immediately', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    expect(find.text('No decks yet'), findsOneWidget);

    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'New Deck');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    // The new deck is in the table right after the dialog closes.
    expect(find.text('New Deck'), findsOneWidget);
    expect(find.text('No decks yet'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('deck cards show the backend-served counts and learned bar', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    await backend.createNote(
      1,
      const NoteInput(
        question: 'One?',
        option1: 'a',
        option2: 'b',
        option3: 'c',
        option4: 'd',
        answer: 1,
        explanation: '',
        tags: '',
      ),
    );
    await backend.createNote(
      1,
      const NoteInput(
        question: 'Two?',
        option1: 'a',
        option2: 'b',
        option3: 'c',
        option4: 'd',
        answer: 1,
        explanation: '',
        tags: '',
      ),
    );

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    expect(find.text('Spanish'), findsOneWidget);
    // Count tiles: label over value.
    expect(find.text('TOTAL'), findsOneWidget);
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('DUE'), findsOneWidget);
    expect(find.text('2'), findsNWidgets(2)); // TOTAL 2, NEW 2
    expect(find.text('0'), findsOneWidget); // DUE 0
    // No card reviewed yet: nothing learned.
    expect(find.text('0% LEARNED'), findsOneWidget);
  });

  testWidgets('a fresh deck card shows zero counts', (tester) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Empty');

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    expect(find.text('TOTAL'), findsOneWidget);
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('DUE'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(3));
    expect(find.text('0% LEARNED'), findsOneWidget);
  });

  testWidgets('a graduated card raises the learned percentage', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    final note = await backend.createNote(
      1,
      const NoteInput(
        question: 'One?',
        option1: 'a',
        option2: 'b',
        option3: 'c',
        option4: 'd',
        answer: 1,
        explanation: '',
        tags: '',
      ),
    );
    // The fake stores stability 1 on review, which meets
    // CardRules.minIntervalDays — a pass graduates the card.
    await backend.reviewCard(note.id, ReviewGrade.pass);

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    expect(find.text('100% LEARNED'), findsOneWidget);
    expect(find.text('1'), findsOneWidget); // TOTAL 1
    expect(find.text('0'), findsNWidgets(2)); // NEW 0, DUE 0
  });

  testWidgets('wide: deck cards flow three per row', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    for (final name in ['Alpha', 'Beta', 'Gamma', 'Delta']) {
      await backend.createDeck(name);
    }

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 3);

    // The first three cards share a row; the fourth wraps below.
    final tops = tester
        .widgetList<DeckCard>(find.byType(DeckCard))
        .map((card) => tester.getTopLeft(find.byWidget(card)).dy)
        .toList();
    expect(tops[0], tops[1]);
    expect(tops[1], tops[2]);
    expect(tops[3], greaterThan(tops[0]));
  });

  testWidgets('compact: deck cards fall back to one per row', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await backend.createDeck('Alpha');
    await backend.createDeck('Beta');

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 1);
  });

  testWidgets('clear button appears with text and clears the query', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Clear search'), findsNothing);

    await tester.enterText(find.byType(TextField), 'span');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clear search'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Clear search'), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    // Clearing restores the full list.
    expect(find.text('Spanish'), findsOneWidget);
  });

  testWidgets('search filters decks by name and shows a no-match state', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    await backend.createDeck('French');
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    expect(find.text('Spanish'), findsOneWidget);
    expect(find.text('French'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'span');
    await tester.pumpAndSettle();
    expect(find.text('Spanish'), findsOneWidget);
    expect(find.text('French'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
    expect(find.text('Spanish'), findsNothing);
    expect(find.text('French'), findsNothing);
  });

  testWidgets('deck card shows a click cursor and lifts on hover', (
    tester,
  ) async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    List<Offset> shadowOffsets() => tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => (c.decoration as BoxDecoration?)?.boxShadow)
        .whereType<List<BoxShadow>>()
        .expand((s) => s)
        .map((s) => s.offset)
        .toList();

    expect(shadowOffsets(), contains(const Offset(4, 4)));
    expect(shadowOffsets(), isNot(contains(const Offset(6, 6))));

    // The card's InkWell carries an explicit click cursor — its
    // default (adaptiveClickable) is the basic arrow on desktop.
    final inkWell = tester.widget<InkWell>(
      find.descendant(
        of: find.byType(DeckCard),
        matching: find.byType(InkWell),
      ),
    );
    expect(inkWell.mouseCursor, SystemMouseCursors.click);

    // Hover lifts the card and deepens the hard shadow 4px -> 6px.
    final mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(DeckCard)));
    await tester.pumpAndSettle();
    expect(shadowOffsets(), contains(const Offset(6, 6)));
  });
}