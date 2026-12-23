import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';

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
