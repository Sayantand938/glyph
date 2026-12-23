import 'dart:io';

// Intentional: flt.Theme.of must read the flutter/material theme that
// FlutterMaterialScope provides for flutter_markdown_plus, which is
// built against package:flutter/material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as flt;
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';

import '../media/media_scope.dart';
import 'csv_table.dart';
import 'flutter_material_scope.dart';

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

// ---- block parsing ------------------------------------------------------

/// The block-level constructs [RichContent] understands.
sealed class RichBlock {
  const RichBlock();
}

class MarkdownBlock extends RichBlock {
  const MarkdownBlock(this.text);
  final String text;
}

class MathBlock extends RichBlock {
  const MathBlock(this.tex);
  final String tex;
}

class CsvBlock extends RichBlock {
  const CsvBlock(this.csv);
  final String csv;
}

class ImageBlock extends RichBlock {
  const ImageBlock(this.ref);
  final String ref;
}

final RegExp _imageLine = RegExp(r'^!\[\]\((media/[^)\s]+)\)\s*$');
final RegExp _csvFenceOpen = RegExp(r'^```csv\s*$');

/// Splits [source] into rich blocks. Fenced ` ```csv ` blocks, `$$...$$`
/// math blocks and standalone image lines are extracted; everything else
/// stays markdown (inline `$...$` math is handled at render time by
/// [MathInlineSyntax]). Unclosed fences render what was collected rather
/// than dropping content.
List<RichBlock> parseRichBlocks(String source) {
  final blocks = <RichBlock>[];
  final markdown = StringBuffer();
  final lines = source.split('\n');
  var i = 0;

  void flushMarkdown() {
    final text = markdown.toString().trim();
    if (text.isNotEmpty) blocks.add(MarkdownBlock(text));
    markdown.clear();
  }

  while (i < lines.length) {
    final line = lines[i];
    final trimmed = line.trim();

    if (_csvFenceOpen.hasMatch(trimmed)) {
      flushMarkdown();
      final csv = StringBuffer();
      i++;
      while (i < lines.length && lines[i].trim() != '```') {
        csv.writeln(lines[i]);
        i++;
      }
      i++; // skip the closing fence (or run off the end)
      blocks.add(CsvBlock(csv.toString().trim()));
      continue;
    }

    if (trimmed.startsWith(r'$$')) {
      flushMarkdown();
      String tex;
      if (trimmed.length > 4 && trimmed.endsWith(r'$$')) {
        // Single-line block: $$...$$
        tex = trimmed.substring(2, trimmed.length - 2);
        i++;
      } else {
        // Multi-line block: collect until the closing $$.
        final body = StringBuffer();
        var rest = trimmed.substring(2);
        i++;
        while (true) {
          if (rest.endsWith(r'$$')) {
            body.write(rest.substring(0, rest.length - 2));
            break;
          }
          body.writeln(rest);
          if (i >= lines.length) break; // unclosed — keep what we have
          rest = lines[i];
          i++;
        }
        tex = body.toString().trim();
      }
      if (tex.isNotEmpty) blocks.add(MathBlock(tex));
      continue;
    }

    final imageMatch = _imageLine.firstMatch(trimmed);
    if (imageMatch != null) {
      flushMarkdown();
      blocks.add(ImageBlock(imageMatch[1]!));
      i++;
      continue;
    }

    markdown.writeln(line);
    i++;
  }
  flushMarkdown();
  return blocks;
}

// ---- inline math --------------------------------------------------------

/// Matches inline `$...$` math inside markdown text and emits a `math`
/// element for [MathInlineBuilder] to render.
class MathInlineSyntax extends md.InlineSyntax {
  MathInlineSyntax() : super(r'\$([^$\n]+?)\$');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element.text('math', match[1]!));
    return true;
  }
}

/// Renders a `math` inline element as a KaTeX widget flowing with the
/// surrounding paragraph text. Invalid TeX falls back to monospace
/// source instead of breaking the paragraph.
class MathInlineBuilder extends MarkdownElementBuilder {
  MathInlineBuilder();

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final style = parentStyle ?? preferredStyle;
    return Math.tex(
      element.textContent,
      mathStyle: MathStyle.text,
      textStyle: style,
      onErrorFallback: (exception) => Text(
        element.textContent,
        style: style?.copyWith(fontFamily: 'monospace'),
      ),
    );
  }
}

// ---- media images -------------------------------------------------------

/// Renders a `media/<file>` reference as an image from the app's media
/// directory. Missing files, invalid references and load failures show
/// a monochrome placeholder — tap it to retry the load.
class MediaImage extends StatefulWidget {
  const MediaImage({super.key, required this.ref});

  final String ref;

  @override
  State<MediaImage> createState() => _MediaImageState();
}

class _MediaImageState extends State<MediaImage> {
  int _attempt = 0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final store = MediaScope.maybeOf(context);
    if (store == null || !store.isValidRef(widget.ref)) {
      return _placeholder(context, 'Invalid media reference');
    }
    final file = File(store.resolvePath(widget.ref));
    if (!file.existsSync()) {
      return _placeholder(context, 'Image not found');
    }
    return Container(
      key: ValueKey('${widget.ref}:$_attempt'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.file(
        file,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            _placeholder(context, 'Could not load image'),
      ),
    );
  }

  Widget _placeholder(BuildContext context, String message) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () => setState(() => _attempt++),
        borderRadius: BorderRadius.circular(4),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.broken_image_outlined,
                color: scheme.onSurface.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              Text(
                'Tap to retry',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
