import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'app_icon.dart';

/// Blue filled add button — icon only.
/// Uses M3 IconButton.filled for ripple/hover/press behavior.
/// Icon is a shared SVG — same file as React.
/// Mirrors React's AddButton.jsx.
class AddButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String tooltip;

  const AddButton({super.key, this.onPressed, this.tooltip = 'Add deck'});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;

    // All colors from the theme tokens — nothing hardcoded here.
    return IconButton(
      onPressed: onPressed,
      icon: AppIcon(AppIconName.plus, size: 20, color: colors.textPrimary),
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceBg,
        foregroundColor: colors.textPrimary,
        hoverColor: colors.hoverFill,
        highlightColor: colors.pressedFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(colors.borderRadius),
          side: BorderSide(color: colors.borderColor, width: colors.borderWidth),
        ),
        // Width fixed at 44; height intentionally NOT fixed — the home
        // search row uses CrossAxisAlignment.stretch so this button matches
        // the TextField's height exactly (was fixedSize 44x44, which left
        // the button visibly shorter and floating centered next to the
        // taller search field).
        minimumSize: const Size(44, 44),
        padding: EdgeInsets.zero,
      ),
      tooltip: tooltip,
    );
  }
}
