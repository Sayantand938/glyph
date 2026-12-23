import 'package:flutter_test/flutter_test.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/app.dart';
import 'package:glyph/shared/widgets/flag_badge.dart';
import 'helpers/fake_glyph_backend.dart';

/// Deck info stats groups: the expanded per-deck statistics served by
/// [GlyphBackend.getDeckStats] render as grouped stat cards below the
/// actions column.
void main() {
  Future<FakeGlyphBackend> seededBackend() async {
    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    for (final q in ['One', 'Two', 'Three']) {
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
    // Fake card ids == note ids (1:1 rule). Card 1 passes (review),
    // card 2 fails (learning), card 3 passes then fails (relearning).
    await backend.reviewCard(1, ReviewGrade.pass);
    await backend.reviewCard(2, ReviewGrade.fail);
    await backend.reviewCard(3, ReviewGrade.pass);
    await backend.reviewCard(3, ReviewGrade.fail);
    await backend.setCardFlag(1, CardFlag.red);
    await backend.setCardFlag(2, CardFlag.green);
    return backend;
  }

  String statValue(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key('stat_value_$key'))).data!;

  testWidgets('deck info renders the expanded stats grid', (tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = await seededBackend();
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();

    // Every stat card is present with its label, under its group caption.
    for (final label in [
      'CARD STATES',
      'QUEUE & SCHEDULE',
      'MEMORY & FSRS',
      'ACTIVITY & RETENTION',
      'EXCEPTIONS & FLAGS',
      'New',
      'Learning',
      'Review',
      'Relearning',
      'Due today',
      'Next due',
      'Total notes / cards',
      'Avg stability',
      'Avg difficulty',
      'Avg recall',
      'Reviews (7d)',
      'Reviews (30d)',
      'Retention',
      'Suspended',
      'Leeches',
      'Flags',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    expect(statValue(tester, 'totals'), '3 / 3');
    expect(statValue(tester, 'new'), '0');
    expect(statValue(tester, 'learning'), '1');
    expect(statValue(tester, 'review'), '1');
    expect(statValue(tester, 'relearning'), '1');
    expect(statValue(tester, 'due_today'), '0');
    expect(statValue(tester, 'reviews_7d'), '4');
    expect(statValue(tester, 'reviews_30d'), '4');
    expect(statValue(tester, 'retention'), '50%'); // 2 passes of 4
    expect(statValue(tester, 'suspended'), '0');
    expect(statValue(tester, 'leeches'), '0');
    // Flag chips: color block + count (user-approved hue exception).
    for (final entry in [
      ('red', '1'),
      ('green', '1'),
      ('yellow', '0'),
    ]) {
      final chip = find.byKey(ValueKey('flag-chip-${entry.$1}'));
      expect(chip, findsOneWidget, reason: entry.$1);
      expect(
        find.descendant(of: chip, matching: find.byType(FlagBadge)),
        findsOneWidget,
        reason: '${entry.$1} color block',
      );
      expect(
        find.descendant(of: chip, matching: find.text(entry.$2)),
        findsOneWidget,
        reason: '${entry.$1} count',
      );
    }

    // Reviewed cards exist, so the FSRS averages are real numbers.
    expect(statValue(tester, 'avg_stability'), isNot('—'));
    expect(statValue(tester, 'avg_difficulty'), isNot('—'));
    expect(statValue(tester, 'avg_recall'), isNot('—'));
    // All fake reviews schedule a day out, so something is upcoming.
    expect(statValue(tester, 'next_due'), isNot('—'));

    // Notes are not listed on this screen anymore.
    expect(find.text('One'), findsNothing);
  });

  testWidgets('stats grid reflects suspension and empty averages', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = FakeGlyphBackend();
    await backend.createDeck('Spanish');
    await backend.createNote(
      1,
      const NoteInput(
        question: 'One',
        option1: 'a',
        option2: 'b',
        option3: 'c',
        option4: 'd',
        answer: 1,
        explanation: '',
        tags: '',
      ),
    );
    await backend.setCardSuspended(1, true);

    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();

    expect(statValue(tester, 'new'), '1');
    expect(statValue(tester, 'suspended'), '1');
    // No reviews yet: averages and retention show the empty placeholder.
    expect(statValue(tester, 'avg_stability'), '—');
    expect(statValue(tester, 'avg_recall'), '—');
    expect(statValue(tester, 'retention'), '—');
    expect(statValue(tester, 'reviews_30d'), '0');
    // All three flag chips render with color blocks and zero counts.
    for (final name in ['red', 'green', 'yellow']) {
      final chip = find.byKey(ValueKey('flag-chip-$name'));
      expect(chip, findsOneWidget, reason: name);
      expect(
        find.descendant(of: chip, matching: find.byType(FlagBadge)),
        findsOneWidget,
        reason: '$name color block',
      );
      expect(
        find.descendant(of: chip, matching: find.text('0')),
        findsOneWidget,
        reason: '$name count',
      );
    }
  });

  testWidgets('stats grid does not overflow on a narrow surface', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = await seededBackend();
    await tester.pumpWidget(GlyphApp(backend: backend));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spanish'));
    await tester.pumpAndSettle();

    // Overflow throws in the test framework — reaching this point
    // means the groups, buttons, and cards all fit at 360dp.
    expect(find.text('Total notes / cards'), findsOneWidget);
    expect(statValue(tester, 'totals'), '3 / 3');
    expect(find.text('Study now'), findsOneWidget);
  });
}
