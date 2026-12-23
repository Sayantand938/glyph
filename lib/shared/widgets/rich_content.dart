// Intentional: flt.Theme.of must read the flutter/material theme that
// FlutterMaterialScope provides for flutter_markdown_plus, which is
// built against package:flutter/material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as flt;
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:material_ui/material_ui.dart';

import 'csv_table.dart';
import 'flutter_material_scope.dart';
import 'math_inline.dart';
import 'media_image.dart';
import 'rich_blocks.dart';

export 'math_inline.dart';
export 'media_image.dart';
export 'rich_blocks.dart';

/// Renders a note field as rich content:
///
/// - Markdown text (raw HTML is escaped by the markdown renderer, never
///   injected)
/// - Inline `$...$` math and block `$$...$$` math, rendered as KaTeX
///   via flutter_math_fork; invalid TeX falls back to monospace source
/// - ` ```csv ` fenced blocks as real [CsvTable] widgets (malformed CSV
///   falls back to raw text inside the table widget)
/// - Standalone `![](media/<file>)` lines as images from the app's media
///   directory, with a tap-to-retry placeholder on load failure
///
/// Used by the study prompt, the browse preview, and the note editor's
/// live preview so every surface renders note content identically.
///
/// Block parsing lives in [rich_blocks.dart], inline math in
/// [math_inline.dart], and media images in [media_image.dart].
class RichContent extends StatelessWidget {
  const RichContent({
    super.key,
    required this.text,
    this.textStyle,
    this.selectable = true,
  });

  final String text;

  /// Base style merged into markdown paragraphs and math blocks — lets
  /// callers keep their visual hierarchy (question vs option vs
  /// explanation) while still getting rich rendering.
  final TextStyle? textStyle;

  /// Whether the text supports long-press selection. Browse cards
  /// pass `false` so a long-press anywhere on the card enters select
  /// mode instead of starting a text selection (which would win the
  /// gesture arena over the card's own long-press handler).
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final blocks = parseRichBlocks(text);
    // flutter_markdown_plus and flutter_math_fork are built against
    // package:flutter/material — the scope adapter gives them a
    // monochrome flutter/material theme inside the material_ui app.
    return FlutterMaterialScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final block in blocks) _renderBlock(context, block),
        ],
      ),
    );
  }

  Widget _renderBlock(BuildContext context, RichBlock block) {
    final scheme = Theme.of(context).colorScheme;
    return switch (block) {
      MarkdownBlock(:final text) => _renderMarkdown(context, text),
      MathBlock(:final tex) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Math.tex(
            tex,
            mathStyle: MathStyle.display,
            textStyle: TextStyle(color: scheme.onSurface).merge(textStyle),
            onErrorFallback: (exception) =>
                _mathFallback(context, tex),
          ),
        ),
      ),
      CsvBlock(:final csv) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: CsvTable(source: csv),
      ),
      ImageBlock(:final ref) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: MediaImage(ref: ref),
      ),
    };
  }

  Widget _renderMarkdown(BuildContext context, String text) {
    final scheme = Theme.of(context).colorScheme;
    // Inside FlutterMaterialScope, flt.Theme.of resolves the adapted
    // monochrome flutter/material theme.
    final styleSheet = MarkdownStyleSheet.fromTheme(
      flt.Theme.of(context),
    ).copyWith(
      p: TextStyle(
        color: scheme.onSurface,
        fontFamily: 'JetBrains Mono',
      ).merge(textStyle),
      code: TextStyle(
        color: scheme.onSurface,
        fontFamily: 'monospace',
        backgroundColor: scheme.surfaceContainer,
      ),
    );
    return MarkdownBody(
      data: text,
      selectable: selectable,
      styleSheet: styleSheet,
      inlineSyntaxes: [MathInlineSyntax()],
      builders: {'math': MathInlineBuilder()},
    );
  }

  Widget _mathFallback(BuildContext context, String tex) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      tex,
      style: TextStyle(
        color: scheme.onSurface.withValues(alpha: 0.7),
        fontFamily: 'monospace',
      ),
    );
  }
}
