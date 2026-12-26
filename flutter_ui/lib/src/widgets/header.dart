import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'app_icon.dart';

/// Branding header — logo, app name, settings gear.
/// Uses M3 IconButton for the settings gear (ripple + hover from Material).
/// Icons are shared SVGs — same files as React.
/// Mirrors React's Header.jsx.
class AppHeader extends StatelessWidget {
  final VoidCallback? onSettingsClick;

  const AppHeader({super.key, this.onSettingsClick});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colors.borderColor,
            width: colors.borderWidth,
          ),
        ),
      ),
      child: Row(
        children: [
          // Logo — always white bg + black cube (matches React's bg-white + text-black)
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(colors.borderRadius),
            ),
            child: Center(
              child: AppIcon(
                AppIconName.cube,
                size: 20,
                color: const Color(0xFF000000),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text('Glyph', style: context.textBrand),
          const Spacer(),
          // Settings gear — opens theme settings dialog
          _buildSettingsButton(context, colors),
        ],
      ),
    );
  }

  Widget _buildSettingsButton(BuildContext context, AppThemeColors colors) {
    return IconButton(
      onPressed: onSettingsClick,
      icon: AppIcon(
        AppIconName.gear,
        size: 20,
        color: colors.textPrimary,
      ),
      style: IconButton.styleFrom(
        foregroundColor: colors.textPrimary,
        backgroundColor: colors.surfaceBg,
        hoverColor: colors.cardBgHover,
        highlightColor: colors.cardBgHover,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(colors.borderRadius),
          side: BorderSide(color: colors.borderColor, width: colors.borderWidth),
        ),
        fixedSize: const Size(44, 44),
        minimumSize: const Size(44, 44),
        maximumSize: const Size(44, 44),
        padding: EdgeInsets.zero,
      ).copyWith(
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          return colors.textPrimary;
        }),
      ),
      tooltip: 'Settings',
    );
  }
}
