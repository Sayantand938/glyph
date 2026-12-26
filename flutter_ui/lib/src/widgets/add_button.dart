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

    // Terminal: dark surface bg, subtle dark green border, bright green icon
    return IconButton(
      onPressed: onPressed,
      icon: AppIcon(AppIconName.plus, size: 20, color: const Color(0xFF00FF41)),
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xFF001A00), // --term-surface
        foregroundColor: const Color(0xFF00FF41),
        hoverColor: const Color(0x1A00FF41), // rgba(0,255,65,0.1) on hover
        highlightColor: const Color(0x1A00FF41),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(colors.borderRadius),
          side: const BorderSide(color: Color(0xFF003B00), width: 1.0), // --term-dark
        ),
        fixedSize: const Size(44, 44),
        minimumSize: const Size(44, 44),
        maximumSize: const Size(44, 44),
        padding: EdgeInsets.zero,
      ),
      tooltip: tooltip,
    );
  }
}
