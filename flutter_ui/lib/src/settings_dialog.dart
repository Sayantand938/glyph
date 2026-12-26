import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'theme/app_theme_provider.dart';

/// Settings dialog — shows app info. Terminal is the only theme.
/// Matches React's SettingsDialog.jsx + Dialog.jsx terminal styling:
/// panel bg #000000, border 1px #00FF41, green glow shadow.
class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;

    return AlertDialog(
      backgroundColor: colors.scaffoldBg, // #000000 — React uses --term-bg for dialog panel
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(colors.borderRadius),
        side: BorderSide(color: colors.textPrimary, width: colors.borderWidth), // #00FF41 border
      ),
      title: Text('Settings', style: TextStyle(color: colors.textPrimary)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'THEME',
            style: TextStyle(
              color: colors.textPrimary, // #00FF41 — React text-zinc-500 → green
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.6, // React tracking-wider = 0.05em @12px
            ),
          ),
          const SizedBox(height: 12), // React gap-3 = 12px
          // Theme info card — React wraps in bg-zinc-800/50 box (→ #001A00)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colors.cardBg, // #001A00
              borderRadius: BorderRadius.circular(colors.borderRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Terminal',
                  style: TextStyle(
                    color: colors.textPrimary, // #00FF41
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Retro green phosphor CRT',
                  style: TextStyle(
                    color: colors.textPrimary, // #00FF41 — React text-zinc-500 → green
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows the settings dialog with a dimmed, blurred backdrop
/// (matches React's `bg-black/60 backdrop-blur-sm` overlay).
/// Dismissible by tapping the barrier or pressing Escape.
Future<void> showSettingsDialog(BuildContext context) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close settings',
    barrierColor: Colors.black.withValues(alpha: 0.6),
    pageBuilder: (context, animation, secondaryAnimation) {
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
        child: const SettingsDialog(),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
}
