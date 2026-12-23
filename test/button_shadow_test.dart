import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/shared/widgets/empty_state.dart';
import 'package:glyph/shared/widgets/error_state.dart';
import 'package:glyph/ui/components/app_button.dart';
import 'package:glyph/theme/glyph_theme.dart';

/// The two button types: canvas-filled surfaces cast the solid ink
/// shadow; ink-filled (primary) surfaces cast the gray-tone shadow
/// (ink at 50%) — a solid ink shadow would merge into the ink fill
/// and disappear. These tests pin that rule on the shared state
/// widgets' action buttons.
void main() {
  Widget host(Widget child) => MaterialApp(
    theme: buildGlyphTheme(Brightness.dark),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: Padding(padding: const EdgeInsets.all(40), child: child),
      ),
    ),
  );

  /// Every box shadow inside [scope], as (color, offset) pairs.
  List<BoxShadow> shadowsWithin(WidgetTester tester, Finder scope) => tester
      .widgetList<Container>(
        find.descendant(of: scope, matching: find.byType(Container)),
      )
      .map((c) => (c.decoration as BoxDecoration?)?.boxShadow)
      .whereType<List<BoxShadow>>()
      .expand((s) => s)
      .toList();

  testWidgets('EmptyState action: ink-filled button casts gray-tone shadow', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        EmptyState(
          icon: Icons.check_circle_outline,
          title: 'All caught up',
          subtitle: 'No cards are due.',
          actionLabel: 'Back to deck',
          onAction: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The action is the shared primary AppButton.
    expect(find.widgetWithText(FilledButton, 'Back to deck'), findsOneWidget);

    final context = tester.element(find.byType(AppButton));
    final ink = Theme.of(context).colorScheme.onSurface;

    final buttonShadows = shadowsWithin(tester, find.byType(AppButton));
    expect(buttonShadows, hasLength(1));
    expect(buttonShadows.single.color, ink.withValues(alpha: 0.5));

    // The card around it is canvas-filled: solid ink shadow.
    final cardShadows = shadowsWithin(tester, find.byType(EmptyState));
    expect(cardShadows.map((s) => s.color), contains(ink));
  });

  testWidgets('ErrorState retry: ink-filled button casts gray-tone shadow', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        ErrorState(
          title: 'Could not load cards',
          message: 'boom',
          onRetry: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);

    final context = tester.element(find.byType(AppButton));
    final ink = Theme.of(context).colorScheme.onSurface;

    final buttonShadows = shadowsWithin(tester, find.byType(AppButton));
    expect(buttonShadows, hasLength(1));
    expect(buttonShadows.single.color, ink.withValues(alpha: 0.5));
  });
}
