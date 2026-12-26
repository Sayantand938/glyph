import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// MarkdownText — renders markdown + LaTeX math.
///
/// Supports $...$ (inline math) and $$...$$ (block math).
/// Markdown formatting (bold, italic, code, lists, etc.) is rendered
/// via flutter_markdown. Math expressions are rendered via flutter_math_fork.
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

    if (parts.length == 1 && parts.first.type == _PartType.text) {
      // No math — just render markdown
      return MarkdownBody(
        data: data,
        styleSheet: _markdownStyleSheet(effectiveStyle),
      );
    }

    // Mixed content — render each part
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: parts.map((part) {
        if (part.type == _PartType.inlineMath) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Math.tex(
              part.content,
              mathStyle: MathStyle.text,
              textStyle: effectiveStyle.copyWith(color: AppColors.white),
              onErrorFallback: (err) => Text(
                part.content,
                style: effectiveStyle.copyWith(color: AppColors.red500),
              ),
            ),
          );
        } else if (part.type == _PartType.blockMath) {
          return Padding(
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
                  part.content,
                  style: effectiveStyle.copyWith(color: AppColors.red500),
                ),
              ),
            ),
          );
        } else {
          return MarkdownBody(
            data: part.content,
            styleSheet: _markdownStyleSheet(effectiveStyle),
          );
        }
      }).toList(),
    );
  }

  /// Parse text into segments of plain text, inline math ($...$), and block math ($$...$$).
  static List<_MathPart> _parseMath(String text) {
    final parts = <_MathPart>[];
    final blockRegex = RegExp(r'\$\$([^$]+)\$\$');
    final inlineRegex = RegExp(r'\$([^$]+)\$');

    var remaining = text;

    while (remaining.isNotEmpty) {
      // Check for block math first ($$...$$)
      final blockMatch = blockRegex.firstMatch(remaining);
      final inlineMatch = inlineRegex.firstMatch(remaining);

      if (blockMatch != null &&
          (inlineMatch == null || blockMatch.start <= inlineMatch.start)) {
        // Add text before the block math
        if (blockMatch.start > 0) {
          parts.add(_MathPart(
            _PartType.text,
            remaining.substring(0, blockMatch.start),
          ));
        }
        parts.add(_MathPart(_PartType.blockMath, blockMatch.group(1)!.trim()));
        remaining = remaining.substring(blockMatch.end);
      } else if (inlineMatch != null) {
        // Add text before the inline math
        if (inlineMatch.start > 0) {
          parts.add(_MathPart(
            _PartType.text,
            remaining.substring(0, inlineMatch.start),
          ));
        }
        parts.add(_MathPart(_PartType.inlineMath, inlineMatch.group(1)!.trim()));
        remaining = remaining.substring(inlineMatch.end);
      } else {
        // No more math — add remaining text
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
