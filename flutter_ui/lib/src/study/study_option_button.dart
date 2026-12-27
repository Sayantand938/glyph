import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/markdown_text.dart';

/// A single MCQ option button with feedback states.
/// Shows number badge, label, and ✓/✗ icon after answering.
/// Terminal styling matches React theme.css .btn + OptionButton.jsx:
///   normal:  surface bg, faint border, bright bold wide-spaced label
///   correct: 6% green bg, green border, filled green badge
///   wrong:   4% red bg, red border, filled red badge — label stays green
class StudyOptionButton extends StatelessWidget {
  final int index;
  final String label;
  final bool isSelected;
  final bool isCorrect;
  final bool showFeedback;
  final VoidCallback onTap;

  const StudyOptionButton({
    super.key,
    required this.index,
    required this.label,
    required this.isSelected,
    required this.isCorrect,
    required this.showFeedback,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;

    // Default (unanswered or unselected after feedback)
    Color bgColor = colors.cardBg;
    Color borderColor = colors.borderColor;
    Color badgeBg = colors.surfaceBg;
    Color badgeBorder = colors.borderColor;
    Color badgeFg = colors.textMuted;
    Color textColor = colors.textPrimary; // React: label always text-term-green
    Color? feedbackIconColor;
    String? feedbackIcon;
    double opacity = 1.0;

    if (showFeedback) {
      if (isCorrect) {
        // Correct answer: very subtle green tint, green border, filled green badge
        bgColor = colors.correctBg;
        borderColor = colors.textPrimary; // --term-green
        badgeBg = colors.textPrimary; // filled green
        badgeBorder = colors.textPrimary;
        badgeFg = const Color(0xFF000000); // black text on green
        textColor = colors.textPrimary;
        feedbackIcon = '✓';
        feedbackIconColor = colors.textPrimary;
      } else if (isSelected && !isCorrect) {
        // Wrong answer: very subtle red tint, red border, filled red badge
        bgColor = colors.wrongBg;
        borderColor = colors.accentError; // --term-red
        badgeBg = colors.accentError; // filled red
        badgeBorder = colors.accentError;
        badgeFg = const Color(0xFF000000); // black text on red
        // React keeps the label bright green on wrong answers — only the
        // badge, border, bg tint and ✗ icon go red.
        textColor = colors.textPrimary;
        feedbackIcon = '✗';
        feedbackIconColor = colors.accentError;
      } else {
        // Unselected after feedback: dimmed
        opacity = 0.5;
      }
    }

    return Opacity(
      opacity: opacity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: showFeedback ? null : onTap,
          borderRadius: BorderRadius.circular(colors.borderRadius),
          hoverColor: showFeedback
              ? Colors.transparent
              : colors.textPrimary.withValues(alpha: 0.05),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(colors.borderRadius),
              border: Border.all(color: borderColor, width: colors.borderWidth),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(colors.borderRadius * 0.75),
                    border: Border.all(color: badgeBorder, width: colors.borderWidth),
                  ),
                  child: Center(
                    child: Text(
                      '$index',
                      style: context.textBody.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: badgeFg,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MarkdownText(
                    // Never case-transform option content: labels can contain
                    // LaTeX (e.g. $\frac{1}{2}$) and uppercasing corrupts the
                    // commands (\frac -> \FRAC is invalid, math fails to parse
                    // and renders as raw red source). React had the same bug
                    // via .btn's text-transform: uppercase — fixed there with
                    // normal-case on the content span.
                    data: label,
                    // React .btn: font-weight 700 + letter-spacing 0.1em (1.6px)
                    style: context.textBody.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.6,
                    ),
                  ),
                ),
                if (feedbackIcon != null)
                  Text(
                    feedbackIcon,
                    style: TextStyle(color: feedbackIconColor, fontSize: 18),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
