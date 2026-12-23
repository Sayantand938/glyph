import 'package:flutter_test/flutter_test.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/app.dart';
import 'package:glyph/features/settings/settings_page.dart';
import 'package:glyph/ui/components/app_input.dart';
import 'helpers/fake_glyph_backend.dart';

/// Phase 4 responsive audit — every screen pumped at the two target
/// viewports: narrow phone (360dp) and wide desktop (1200dp).
///
/// Flutter's test binding throws on RenderFlex overflow, so simply
/// pumping and interacting with each screen at these sizes IS the
/// overflow audit. Touch targets are measured explicitly where the
/// spec calls for >= 48dp.
void main() {
  const narrow = Size(360, 800);
  const wide = Size(1200, 800);

  Future<FakeGlyphBackend> seededBackend() async {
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
        explanation: 'Common greeting with **markdown** and \$math\$.',
        tags: 'spanish, basics',
      ),
    );
    await backend.createNote(
      1,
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
    return backend;
  }

  Future<void> pumpAt(
    WidgetTester tester,
    Size size,
    FakeGlyphBackend backend,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
  }

  for (final (label, size) in [('narrow 360dp', narrow), ('wide 1200dp', wide)]) {
    group(label, () {
      testWidgets('home: deck list renders without overflow', (tester) async {
        final backend = await seededBackend();
        await pumpAt(tester, size, backend);
        expect(find.text('Spanish'), findsOneWidget);
        // The settings gear is a 48dp-class touch target.
        final gear = find.byTooltip('Settings');
        expect(tester.getSize(gear).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(gear).height, greaterThanOrEqualTo(48));
      });

      testWidgets('home: empty state renders without overflow', (tester) async {
        await pumpAt(tester, size, FakeGlyphBackend());
        expect(find.text('No decks yet'), findsOneWidget);
        final create = find.widgetWithText(FilledButton, 'Create deck');
        expect(tester.getSize(create).height, greaterThanOrEqualTo(48));
      });

      testWidgets('deck detail: stats, actions, study button', (tester) async {
        final backend = await seededBackend();
        await pumpAt(tester, size, backend);
        await tester.tap(find.text('Spanish'));
        await tester.pumpAndSettle();
        expect(find.text('Study now'), findsOneWidget);
        expect(find.text('Add note'), findsOneWidget);
        expect(find.text('Browse cards'), findsOneWidget);
        // Notes are not listed on the deck info screen anymore.
        expect(find.text('How do you say hello?'), findsNothing);
        final study = find.widgetWithText(FilledButton, 'Study now');
        expect(tester.getSize(study).height, greaterThanOrEqualTo(48));
      });

      testWidgets('note editor: full form scrolls without overflow', (
        tester,
      ) async {
        final backend = await seededBackend();
        await pumpAt(tester, size, backend);
        await tester.tap(find.text('Spanish'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add note'));
        await tester.pumpAndSettle();
        expect(find.text('Add note'), findsOneWidget);
        // Every field is reachable by scrolling.
        await tester.scrollUntilVisible(
          find.text('e.g., algorithms, searching'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text('e.g., algorithms, searching'),
          findsOneWidget,
        );
        final add = find.widgetWithText(FilledButton, 'Add');
        await tester.scrollUntilVisible(
          add,
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
      });

      testWidgets('study: prompt and revealed states render', (tester) async {
        final backend = await seededBackend();
        await pumpAt(tester, size, backend);
        await tester.tap(find.text('Spanish'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Study now'));
        await tester.pumpAndSettle();
        expect(find.text('Show answer'), findsOneWidget);
        final show = find.widgetWithText(FilledButton, 'Show answer');
        expect(tester.getSize(show).height, greaterThanOrEqualTo(48));

        await tester.tap(show);
        await tester.pumpAndSettle();
        expect(find.text('Pass'), findsOneWidget);
        expect(find.text('Fail'), findsOneWidget);
        final pass = find.widgetWithText(FilledButton, 'Pass');
        expect(tester.getSize(pass).height, greaterThanOrEqualTo(48));
      });

      testWidgets('browse: list, search, and cards render', (tester) async {
        final backend = await seededBackend();
        await pumpAt(tester, size, backend);
        // Browse is reached through the deck info screen.
        await tester.tap(find.text('Spanish'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Browse cards'));
        await tester.pumpAndSettle();
        expect(find.text('How do you say hello?'), findsOneWidget);
        // Search field with DSL hint; long-press enters select mode.
        expect(find.byType(AppInput), findsOneWidget);
        final question = find.text('How do you say hello?');
        await tester.ensureVisible(question);
        await tester.pumpAndSettle();
        await tester.longPressAt(tester.getCenter(question));
        await tester.pumpAndSettle();
        expect(find.text('1 selected'), findsOneWidget);
      });

      testWidgets('settings: all sections render without overflow', (
        tester,
      ) async {
        final backend = await seededBackend();
        await pumpAt(tester, size, backend);
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Appearance'), findsOneWidget);
        expect(find.text('Tags'), findsOneWidget);
        expect(find.text('FSRS scheduling'), findsOneWidget);
        // Scroll through the whole page — any overflow throws.
        await tester.scrollUntilVisible(
          find.text('Optimize now'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Optimize now'), findsOneWidget);
      });
    });
  }

  testWidgets('settings page stands alone at 360dp (direct pump)', (
    tester,
  ) async {
    // Direct pump catches overflow in the page itself, independent of
    // the navigation shell.
    tester.view.physicalSize = narrow;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = await seededBackend();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: SettingsPage(
          backend: backend,
          initialThemeMode: ThemeMode.system,
          onThemeModeChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('FSRS scheduling'), findsOneWidget);
  });
}
