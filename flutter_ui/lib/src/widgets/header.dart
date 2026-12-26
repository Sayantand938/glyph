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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.zinc800, width: 0.6),
        ),
      ),
      child: Row(
        children: [
          // Logo — white rounded square with black cube icon
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: AppIcon(
                AppIconName.cube,
                size: 20,
                color: Colors.black,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text('Glyph', style: AppText.brand),
          const Spacer(),
          // Settings gear — M3 IconButton with ghost styling
          // Placeholder: acknowledges the click with a snackbar until the
          // Settings page is built (AGENTS.md "Known gaps").
          IconButton(
            onPressed: () {
              onSettingsClick?.call();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Settings coming soon')),
                );
            },
            icon: const AppIcon(AppIconName.gear, size: 20),
            style: IconButton.styleFrom(
              foregroundColor: AppColors.zinc400,
              hoverColor: AppColors.zinc800,
              highlightColor: AppColors.zinc800,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              fixedSize: const Size(44, 44),
              minimumSize: const Size(44, 44),
              maximumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
            ).copyWith(
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.hovered)) {
                  return AppColors.white;
                }
                return AppColors.zinc400;
              }),
            ),
            tooltip: 'Settings',
          ),
        ],
      ),
    );
  }
}
