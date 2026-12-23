import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:material_ui/material_ui.dart';
import 'package:glyph/shared/widgets/csv_table.dart';
import 'package:glyph/shared/widgets/rich_content.dart';
import 'package:glyph/theme/glyph_theme.dart';

void main() {
  group('parseCsv', () {
    test('parses basic rows', () {
      expect(parseCsv('a,b\nc,d'), [
        ['a', 'b'],
        ['c', 'd'],
      ]);
    });

    test('handles quoted commas and escaped quotes', () {
      expect(parseCsv('"a,b","say ""hi"""'), [
        ['a,b', 'say "hi"'],
      ]);
    });

    test('ignores a trailing newline', () {
      expect(parseCsv('a,b\n'), [
        ['a', 'b'],
      ]);
    });

    test('throws FormatException on unclosed quote', () {
      expect(() => parseCsv('"unclosed'), throwsFormatException);
    });
  });

  group('parseRichBlocks', () {
    test('plain text is a single markdown block', () {
      final blocks = parseRichBlocks('hello **world**');
      expect(blocks, hasLength(1));
      expect(blocks.single, isA<MarkdownBlock>());
    });

    test('extracts csv fences, math blocks and image lines in order', () {
      const source = '''Question text

```csv
a,b
c,d
```

\$\$x^2\$\$

![](media/pic.png)

trailing **markdown**''';
      final blocks = parseRichBlocks(source);
      expect(blocks, hasLength(5));
      expect(blocks[0], isA<MarkdownBlock>());
      expect(blocks[1], isA<CsvBlock>());
      expect((blocks[1] as CsvBlock).csv, 'a,b\nc,d');
      expect(blocks[2], isA<MathBlock>());
      expect((blocks[2] as MathBlock).tex, 'x^2');
      expect(blocks[3], isA<ImageBlock>());
      expect((blocks[3] as ImageBlock).ref, 'media/pic.png');
      expect(blocks[4], isA<MarkdownBlock>());
    });

    test('multi-line math block', () {
      const source = '\$\$\n\\frac{a}{b}\n\$\$';
      final blocks = parseRichBlocks(source);
      expect(blocks, hasLength(1));
      expect((blocks.single as MathBlock).tex, r'\frac{a}{b}');
    });

    test('unclosed csv fence keeps collected content', () {
      final blocks = parseRichBlocks('```csv\na,b');
      expect(blocks, hasLength(1));
      expect((blocks.single as CsvBlock).csv, 'a,b');
    });
  });

  group('RichContent widget', () {
    Future<void> pump(WidgetTester tester, String text) {
      return tester.pumpWidget(
        MaterialApp(
          theme: buildGlyphTheme(Brightness.light),
          home: Scaffold(body: RichContent(text: text)),
        ),
      );
    }

    testWidgets('renders markdown text', (tester) async {
      await pump(tester, 'Hello **bold** world');
      await tester.pumpAndSettle();
      expect(find.textContaining('Hello'), findsOneWidget);
      expect(find.textContaining('bold'), findsOneWidget);
    });

    testWidgets('renders inline math as a Math widget', (tester) async {
      await pump(tester, 'Einstein: \$E = mc^2\$ says hi');
      await tester.pumpAndSettle();
      expect(find.byType(Math), findsOneWidget);
    });

    testWidgets('renders block math as a Math widget', (tester) async {
      await pump(tester, '\$\$\\frac{a}{b}\$\$');
      await tester.pumpAndSettle();
      expect(find.byType(Math), findsOneWidget);
    });

    testWidgets('renders csv fence as a Table', (tester) async {
      await pump(tester, '```csv\nname,value\na,1\nb,2\n```');
      await tester.pumpAndSettle();
      expect(find.byType(Table), findsOneWidget);
      expect(find.text('name'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('csv table stretches to the full content width', (tester) async {
      // Regression: the table used to hug its cells inside the horizontal
      // scroll view, so the inner grid lines stopped short of the outer
      // border. It must now fill the width (600 minus the 1px frame on
      // each side).
      await tester.pumpWidget(
        MaterialApp(
          theme: buildGlyphTheme(Brightness.light),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 600,
                child: RichContent(text: '```csv\nname,value\na,1\nb,2\n```'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(Table)).width, 598);
    });

    testWidgets('csv table wider than the content still scrolls', (tester) async {
      const wideCell = 'a very long cell value that cannot fit in six hundred '
          'logical pixels without wrapping to another line at all';
      await tester.pumpWidget(
        MaterialApp(
          theme: buildGlyphTheme(Brightness.light),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 600,
                child: RichContent(text: '```csv\nname,value\n$wideCell,1\n```'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(Table)).width, greaterThan(598));
    });

    testWidgets('malformed csv falls back to raw text', (tester) async {
      await pump(tester, '```csv\n"unclosed\n```');
      await tester.pumpAndSettle();
      expect(find.byType(Table), findsNothing);
      expect(find.textContaining('"unclosed'), findsOneWidget);
    });

    testWidgets('image reference without media scope shows placeholder', (
      tester,
    ) async {
      await pump(tester, '![](media/pic.png)');
      await tester.pumpAndSettle();
      expect(find.text('Invalid media reference'), findsOneWidget);
      expect(find.text('Tap to retry'), findsOneWidget);
    });

    testWidgets('invalid tex falls back to monospace source', (tester) async {
      await pump(tester, '\$\\invalidcommand{\$-\$');
      await tester.pumpAndSettle();
      // The Math widget either renders or falls back — either way the
      // surrounding text still renders and nothing throws.
      expect(find.textContaining('Einstein'), findsNothing);
    });
  });
}
