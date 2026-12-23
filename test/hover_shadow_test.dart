import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/features/home/widgets/deck_search_bar.dart';
import 'package:glyph/ui/components/app_input.dart';
import 'package:glyph/features/notes/widgets/option_row.dart';
import 'package:glyph/ui/components/app_button.dart';
import 'package:glyph/theme/glyph_theme.dart';

/// Interaction geometry invariants, asserted through on-screen
/// positions at rest, mid-animation and settled:
///
/// - Buttons lift on hover/press while the hard offset shadow stays
///   put (shadow absolute top-left = container position + shadow
///   offset must not move, foreground does).
/// - Text inputs are precision targets: hover and focus must leave
///   them pixel-stable — neither the foreground nor the shadow may
///   move, so clicking into a field never shifts it under the cursor.
void main() {
  /// The single shadow-casting Container inside [scope].
  Finder shadowBox(WidgetTester tester, Finder scope) {
    final containers = tester.widgetList<Container>(
      find.descendant(of: scope, matching: find.byType(Container)),
    );
    final withShadow = containers.where((c) {
      final decoration = c.decoration as BoxDecoration?;
      return decoration?.boxShadow?.isNotEmpty ?? false;
    }).toList();
    expect(withShadow, hasLength(1));
    return find.byWidget(withShadow.first);
  }

  /// Absolute on-screen top-left of the hard shadow.
  Offset shadowTopLeft(WidgetTester tester, Finder scope) {
    final box = shadowBox(tester, scope);
    final container = tester.widget<Container>(box);
    final shadow = (container.decoration! as BoxDecoration).boxShadow!.first;
    return tester.getTopLeft(box) + shadow.offset;
  }

  /// On-screen top-left of the foreground (the shadow-casting box).
  Offset foregroundTopLeft(WidgetTester tester, Finder scope) =>
      tester.getTopLeft(shadowBox(tester, scope));

  void expectSamePoint(Offset actual, Offset expected) {
    expect(
      (actual - expected).distance,
      lessThan(0.001),
      reason: 'expected $expected, got $actual',
    );
  }

  /// Top-aligned host: a thickening focus border grows the box
  /// downward, so the box's top-left (and its shadow) stays put — the
  /// same layout the editor screens use. A centered host would
  /// re-center the growing box and move the shadow for layout reasons
  /// unrelated to the lift.
  Widget host(Widget child) => MaterialApp(
    theme: buildGlyphTheme(Brightness.dark),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: Padding(padding: const EdgeInsets.all(40), child: child),
      ),
    ),
  );

  Future<TestGesture> mouseHover(WidgetTester tester, Finder target) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(target));
    return mouse;
  }

  testWidgets('AppButton: shadow stays put on hover and press', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(AppButton(label: 'Save', onPressed: () {})),
    );
    await tester.pumpAndSettle();

    final scope = find.byType(AppButton);
    final restShadow = shadowTopLeft(tester, scope);
    final restFg = foregroundTopLeft(tester, scope);

    final mouse = await mouseHover(tester, scope);

    // Hover: mid-animation and settled, the shadow must not move.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    await tester.pumpAndSettle();
    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    expectSamePoint(
      foregroundTopLeft(tester, scope),
      restFg + const Offset(-1, -1),
    );

    // Press: the button sinks 2px into the static shadow.
    await mouse.down(tester.getCenter(scope));
    await tester.pumpAndSettle();
    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    expectSamePoint(
      foregroundTopLeft(tester, scope),
      restFg + const Offset(2, 2),
    );

    await mouse.up();
    await tester.pumpAndSettle();
    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
  });

  testWidgets('AppInput: hover leaves the field pixel-stable', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        SizedBox(
          width: 400,
          child: AppInput(
            controller: TextEditingController(),
            hint: 'Question',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scope = find.byType(AppInput);
    final restShadow = shadowTopLeft(tester, scope);
    final restFg = foregroundTopLeft(tester, scope);

    await mouseHover(tester, scope);
    await tester.pumpAndSettle();

    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    expectSamePoint(foregroundTopLeft(tester, scope), restFg);
  });

  testWidgets('AppInput: focus leaves the field pixel-stable', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        SizedBox(
          width: 400,
          child: AppInput(
            controller: TextEditingController(),
            hint: 'Question',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scope = find.byType(AppInput);
    final restShadow = shadowTopLeft(tester, scope);
    final restFg = foregroundTopLeft(tester, scope);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    expectSamePoint(foregroundTopLeft(tester, scope), restFg);
    await tester.pumpAndSettle();

    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    expectSamePoint(foregroundTopLeft(tester, scope), restFg);
  });

  testWidgets('OptionRow: hover leaves the row pixel-stable', (tester) async {
    await tester.pumpWidget(
      host(
        SizedBox(
          width: 400,
          child: OptionRow(
            index: 1,
            controller: TextEditingController(),
            focusNode: FocusNode(),
            isCorrect: false,
            onMarkCorrect: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scope = find.byType(OptionRow);
    final restShadow = shadowTopLeft(tester, scope);
    final restFg = foregroundTopLeft(tester, scope);

    await mouseHover(tester, scope);
    await tester.pumpAndSettle();

    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    expectSamePoint(foregroundTopLeft(tester, scope), restFg);
  });

  testWidgets('OptionRow: clicking the input leaves the row pixel-stable', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        SizedBox(
          width: 400,
          child: OptionRow(
            index: 1,
            controller: TextEditingController(),
            focusNode: FocusNode(),
            isCorrect: false,
            onMarkCorrect: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scope = find.byType(OptionRow);
    final restShadow = shadowTopLeft(tester, scope);
    final restFg = foregroundTopLeft(tester, scope);
    final restSize = tester.getSize(shadowBox(tester, scope));

    // Click into the option input — the reported pixel-shift bug.
    await tester.tap(
      find.descendant(of: scope, matching: find.byType(TextField)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    expectSamePoint(foregroundTopLeft(tester, scope), restFg);
    expect(tester.getSize(shadowBox(tester, scope)), restSize);
    await tester.pumpAndSettle();

    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    expectSamePoint(foregroundTopLeft(tester, scope), restFg);
    expect(tester.getSize(shadowBox(tester, scope)), restSize);
  });

  testWidgets('DeckSearchBar: focus lifts the field, shadow stays put', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        SizedBox(width: 500, child: DeckSearchBar(isWide: true, onAdd: () {})),
      ),
    );
    await tester.pumpAndSettle();

    final scope = find.byType(DeckSearchBar);
    final restShadow = shadowTopLeft(tester, scope);
    final restFg = foregroundTopLeft(tester, scope);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    await tester.pumpAndSettle();

    expectSamePoint(shadowTopLeft(tester, scope), restShadow);
    expectSamePoint(
      foregroundTopLeft(tester, scope),
      restFg + const Offset(-1, -1),
    );
  });
}
