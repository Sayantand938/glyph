import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// MarkdownText — renders markdown + LaTeX math with proper inline flow.
///
/// Supports $...$ (inline math) and $$...$$ (block math).
/// Inline math flows within text using Text.rich + WidgetSpan.
/// Block math renders as a centered block below the text.
/// Pure markdown (no math) uses flutter_markdown's MarkdownBody.
///
/// Mirrors React's MarkdownText.jsx.
class MarkdownText extends StatelessWidget {
  final String data;
  final TextStyle? style;

  const MarkdownText({
    super.key,
    required this.data,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = style ?? AppText.body;
    final parts = _parseMath(data);

    // No math at all — use full markdown rendering
    if (parts.every((p) => p.type == _PartType.text)) {
      return MarkdownBody(
        data: data,
        styleSheet: _markdownStyleSheet(effectiveStyle),
      );
    }

    // Separate inline content from block math
    final inlineParts = parts.where((p) => p.type != _PartType.blockMath).toList();
    final blockParts = parts.where((p) => p.type == _PartType.blockMath).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Inline content: text + inline math flowing together
        if (inlineParts.isNotEmpty)
          Text.rich(
            TextSpan(
              children: inlineParts.map((part) {
                if (part.type == _PartType.inlineMath) {
                  return WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Math.tex(
                      part.content,
                      mathStyle: MathStyle.text,
                      textStyle: effectiveStyle.copyWith(color: AppColors.white),
                      onErrorFallback: (err) => Text(
                        '\$${part.content}\$',
                        style: effectiveStyle.copyWith(color: AppColors.red500),
                      ),
                    ),
                  );
                } else {
                  // Text segment — parse basic markdown inline styles
                  return _parseInlineMarkdown(part.content, effectiveStyle);
                }
              }).toList(),
            ),
            style: effectiveStyle,
          ),
        // Block math: centered, larger
        ...blockParts.map((part) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: Math.tex(
              part.content,
              mathStyle: MathStyle.display,
              textStyle: effectiveStyle.copyWith(
                color: AppColors.white,
                fontSize: (effectiveStyle.fontSize ?? 14) * 1.2,
              ),
              onErrorFallback: (err) => Text(
                '\$\$${part.content}\$\$',
                style: effectiveStyle.copyWith(color: AppColors.red500),
              ),
            ),
          ),
        )),
      ],
    );
  }

  /// Parse basic inline markdown (**bold**, *italic*, `code`) into TextSpans.
  static InlineSpan _parseInlineMarkdown(String text, TextStyle base) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'(\*\*[^*]+\*\*|\*[^*]+\*|`[^`]+`)');
    var remaining = text;

    while (remaining.isNotEmpty) {
      final match = regex.firstMatch(remaining);
      if (match == null) {
        spans.add(TextSpan(text: remaining, style: base));
        break;
      }
      if (match.start > 0) {
        spans.add(TextSpan(
          text: remaining.substring(0, match.start),
          style: base,
        ));
      }
      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(TextSpan(
          text: token.substring(2, token.length - 2),
          style: base.copyWith(fontWeight: FontWeight.bold, color: AppColors.white),
        ));
      } else if (token.startsWith('*') && token.endsWith('*')) {
        spans.add(TextSpan(
          text: token.substring(1, token.length - 1),
          style: base.copyWith(fontStyle: FontStyle.italic, color: AppColors.zinc400),
        ));
      } else if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(TextSpan(
          text: token.substring(1, token.length - 1),
          style: base.copyWith(
            backgroundColor: AppColors.zinc800,
            color: AppColors.blue500,
            fontSize: (base.fontSize ?? 14) * 0.9,
          ),
        ));
      }
      remaining = remaining.substring(match.end);
    }

    if (spans.length == 1) return spans.first;
    return TextSpan(children: spans);
  }

  /// Parse text into segments of plain text, inline math ($...$), and block math ($$...$$).
  static List<_MathPart> _parseMath(String text) {
    final parts = <_MathPart>[];
    final blockRegex = RegExp(r'\$\$([^$]+)\$\$');
    final inlineRegex = RegExp(r'\$([^$\n]+)\$');

    var remaining = text;

    while (remaining.isNotEmpty) {
      final blockMatch = blockRegex.firstMatch(remaining);
      final inlineMatch = inlineRegex.firstMatch(remaining);

      if (blockMatch != null &&
          (inlineMatch == null || blockMatch.start <= inlineMatch.start)) {
        if (blockMatch.start > 0) {
          parts.add(_MathPart(
            _PartType.text,
            remaining.substring(0, blockMatch.start),
          ));
        }
        parts.add(_MathPart(_PartType.blockMath, blockMatch.group(1)!.trim()));
        remaining = remaining.substring(blockMatch.end);
      } else if (inlineMatch != null) {
        if (inlineMatch.start > 0) {
          parts.add(_MathPart(
            _PartType.text,
            remaining.substring(0, inlineMatch.start),
          ));
        }
        parts.add(_MathPart(_PartType.inlineMath, inlineMatch.group(1)!.trim()));
        remaining = remaining.substring(inlineMatch.end);
      } else {
        parts.add(_MathPart(_PartType.text, remaining));
        break;
      }
    }

    return parts.isEmpty ? [_MathPart(_PartType.text, text)] : parts;
  }

  MarkdownStyleSheet _markdownStyleSheet(TextStyle base) {
    return MarkdownStyleSheet(
      p: base,
      strong: base.copyWith(fontWeight: FontWeight.bold, color: AppColors.white),
      em: base.copyWith(fontStyle: FontStyle.italic, color: AppColors.zinc400),
      code: base.copyWith(
        backgroundColor: AppColors.zinc800,
        color: AppColors.blue500,
        fontSize: (base.fontSize ?? 14) * 0.9,
      ),
      codeblockDecoration: BoxDecoration(
        color: AppColors.zinc900,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.zinc800),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      listBullet: base.copyWith(color: AppColors.zinc400),
      h1: base.copyWith(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.white),
      h2: base.copyWith(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.white),
      h3: base.copyWith(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.white),
      blockquote: base.copyWith(color: AppColors.zinc500, fontStyle: FontStyle.italic),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: AppColors.zinc700, width: 2)),
      ),
      blockquotePadding: const EdgeInsets.only(left: 12),
      a: base.copyWith(color: AppColors.blue500, decoration: TextDecoration.underline),
      horizontalRuleDecoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.zinc800, width: 1)),
      ),
    );
  }
}

enum _PartType { text, inlineMath, blockMath }

class _MathPart {
  final _PartType type;
  final String content;

  const _MathPart(this.type, this.content);
}
