import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme_colors.dart';
import 'themes/terminal_theme.dart';

/// Extension for theme color and text style access.
/// Terminal is the only theme — all values come from [terminalThemeColors].
extension AppThemeContext on BuildContext {
  AppThemeColors get themeColors => terminalThemeColors;
  AppThemeMode get themeMode => AppThemeMode.terminal;

  // ---- Text styles ----

  TextStyle _mono(TextStyle base) {
    return GoogleFonts.jetBrainsMono().merge(base);
  }

  TextStyle get textBrand => _mono(TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: themeColors.textPrimary,
        letterSpacing: -0.5,
      ));

  TextStyle get textModalTitle => _mono(TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: themeColors.textPrimary,
      ));

  TextStyle get textBody => _mono(TextStyle(
        fontSize: 14,
        color: themeColors.textPrimary,
      ));

  TextStyle get textBodyMuted => _mono(TextStyle(
        fontSize: 14,
        color: themeColors.textSecondary,
      ));

  TextStyle get textBodyDim => _mono(TextStyle(
        fontSize: 14,
        color: themeColors.textMuted,
      ));

  TextStyle get textBodyFaint => _mono(TextStyle(
        fontSize: 14,
        color: themeColors.textFaint,
      ));

  TextStyle get textTableHeader => _mono(TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: themeColors.textPrimary,
        letterSpacing: 0.6,
      ));

  TextStyle get textModalSubtitle => _mono(TextStyle(
        fontSize: 14,
        color: themeColors.textPrimary, // React AddDeckModal subtitle: text-term-green
      ));

  // ---- Decorations ----

  BorderRadius get cardRadius => BorderRadius.circular(themeColors.borderRadius);

  BoxDecoration get cardDecoration => BoxDecoration(
        color: themeColors.cardBg,
        borderRadius: cardRadius,
        boxShadow: themeColors.cardShadow,
        border: Border.all(
          color: themeColors.borderColor,
          width: themeColors.borderWidth,
        ),
      );

  BoxDecoration get surfaceDecoration => BoxDecoration(
        color: themeColors.surfaceBg,
        borderRadius: cardRadius,
        border: Border.all(
          color: themeColors.borderColor,
          width: themeColors.borderWidth,
        ),
      );
}
