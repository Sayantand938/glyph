import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Small tag pill displayed above the question or on note cards.
class TagPill extends StatelessWidget {
  final String label;
  final double fontSize;

  const TagPill({super.key, required this.label, this.fontSize = 12});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(colors.borderRadius * 0.75),
        border: Border.all(
          color: colors.borderColor,
          width: colors.borderWidth,
        ),
      ),
      child: Text(
        label.toUpperCase(),
        style: context.textBodyFaint.copyWith(
          fontSize: fontSize,
          color: colors.textMuted,
          letterSpacing: 0.05 * fontSize,
        ),
      ),
    );
  }
}
