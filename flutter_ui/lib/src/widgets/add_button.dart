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
    return IconButton.filled(
      onPressed: onPressed,
      icon: const AppIcon(AppIconName.plus, size: 20, color: AppColors.white),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.blue600,
        foregroundColor: AppColors.white,
        hoverColor: AppColors.blue500,
        highlightColor: AppColors.blue700,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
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
