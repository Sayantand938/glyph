import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Dismissible banner showing import/export result message.
class DeckImportBanner extends StatelessWidget {
  final String message;
  final bool isError;
  final VoidCallback onDismiss;

  const DeckImportBanner({
    super.key,
    required this.message,
    required this.isError,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final color = isError ? colors.accentErrorHover : colors.accentSuccessHover;
    final bgColor = isError ? colors.wrongBg : colors.correctBg;
    final borderColor = isError ? colors.accentError : colors.accentSuccess;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(colors.borderRadius),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: context.textBody.copyWith(fontSize: 13, color: color),
            ),
          ),
          GestureDetector(
            onTap: onDismiss,
            child: Text(
              '✕',
              style: TextStyle(color: color, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
