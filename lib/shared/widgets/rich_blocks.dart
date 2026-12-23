// Block-level parsing for RichContent.
//
// Splits a note field into typed blocks: fenced ` ```csv ` blocks,
// `$$...$$` math blocks and standalone `![](media/<file>)` image
// lines are extracted; everything else stays markdown (inline
// `$...$` math is handled at render time by `MathInlineSyntax`).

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

/// Splits [source] into rich blocks. Unclosed fences render what was
/// collected rather than dropping content.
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
