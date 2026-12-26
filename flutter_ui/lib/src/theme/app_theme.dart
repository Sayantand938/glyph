import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme_colors.dart';

/// Material 3 theme built from theme-aware [AppThemeColors].
/// Rebuilt whenever the active theme mode changes.
ThemeData buildAppTheme(AppThemeColors colors) {
  final mono = GoogleFonts.jetBrainsMono();
  final radius = BorderRadius.circular(colors.borderRadius);
  final textTheme = TextTheme(
    bodyLarge: mono.copyWith(fontSize: 14, color: colors.textPrimary),
    bodyMedium: mono.copyWith(fontSize: 14, color: colors.textPrimary),
    bodySmall: mono.copyWith(fontSize: 12, color: colors.textSecondary),
    titleLarge: mono.copyWith(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: colors.textPrimary,
      letterSpacing: -0.5,
    ),
    titleMedium: mono.copyWith(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: colors.textPrimary,
    ),
    labelLarge: mono.copyWith(fontSize: 14, fontWeight: FontWeight.w500, color: colors.textPrimary),
    labelMedium: mono.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: colors.textPrimary),
    labelSmall: mono.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 1.2,
      color: colors.textMuted,
    ),
  ).apply(fontFamily: mono.fontFamily);

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    visualDensity: VisualDensity.standard,
    scaffoldBackgroundColor: colors.scaffoldBg,
    fontFamily: mono.fontFamily,
    textTheme: textTheme,
    colorScheme: ColorScheme.dark(
      primary: colors.accentPrimary,
      onPrimary: colors.textOnAccent,
      secondary: colors.textSecondary,
      onSecondary: colors.scaffoldBg,
      surface: colors.cardBg,
      onSurface: colors.textPrimary,
      surfaceContainerHighest: colors.surfaceBg,
      onSurfaceVariant: colors.textSecondary,
      outline: colors.borderColor,
      outlineVariant: colors.borderColor,
      error: colors.accentError,
      onError: colors.textOnAccent,
    ),
    splashFactory: InkSparkle.splashFactory,
    highlightColor: Colors.transparent,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.inputBg,
      hintStyle: mono.copyWith(fontSize: 14, color: colors.textFaint),
      border: _outlineBorder(colors.inputBorderColor ?? colors.borderColor, colors.borderWidth, colors.borderRadius),
      enabledBorder: _outlineBorder(colors.inputBorderColor ?? colors.borderColor, colors.borderWidth, colors.borderRadius),
      focusedBorder: _outlineBorder(colors.borderColorFocused, colors.borderWidth, colors.borderRadius),
      errorBorder: _outlineBorder(colors.accentError, colors.borderWidth, colors.borderRadius),
      focusedErrorBorder: _outlineBorder(colors.accentError, colors.borderWidth, colors.borderRadius),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      isDense: true,
    ),
    // All content buttons render as React's .btn: dark surface bg, thin
    // dark-green border, bright green bold wide-spaced text (labels are
    // uppercased at the call sites — Flutter has no text-transform).
    // Hover: 8% green tint + bright border (React .btn:hover).
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colors.surfaceBg,
        foregroundColor: colors.textPrimary,
        disabledBackgroundColor: colors.surfaceBg.withValues(alpha: 0.4),
        disabledForegroundColor: colors.textPrimary.withValues(alpha: 0.4),
        textStyle: mono.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.6,
          color: colors.textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.borderColor, width: colors.borderWidth),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        minimumSize: const Size(0, 48),
      ).copyWith(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) return const Color(0x2600FF41);
          if (states.contains(WidgetState.hovered)) return const Color(0x1400FF41);
          return Colors.transparent;
        }),
        shape: WidgetStateProperty.resolveWith((states) {
          return RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: states.contains(WidgetState.hovered)
                  ? colors.textPrimary
                  : colors.borderColor,
              width: colors.borderWidth,
            ),
          );
        }),
      ),
    ),
    // Cancel/secondary buttons render identically to .btn — React renders
    // Cancel and Save as the same outlined button.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.textPrimary,
        backgroundColor: colors.surfaceBg,
        textStyle: mono.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.6,
          color: colors.textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.borderColor, width: colors.borderWidth),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        minimumSize: const Size(0, 48),
      ).copyWith(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) return const Color(0x2600FF41);
          if (states.contains(WidgetState.hovered)) return const Color(0x1400FF41);
          return Colors.transparent;
        }),
        shape: WidgetStateProperty.resolveWith((states) {
          return RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: states.contains(WidgetState.hovered)
                  ? colors.textPrimary
                  : colors.borderColor,
              width: colors.borderWidth,
            ),
          );
        }),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.textPrimary,
        textStyle: mono.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.6,
          color: colors.textPrimary,
        ),
        shape: RoundedRectangleBorder(borderRadius: radius),
        side: BorderSide(color: colors.borderColor, width: colors.borderWidth),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        minimumSize: const Size(0, 48),
      ).copyWith(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) return const Color(0x2600FF41);
          if (states.contains(WidgetState.hovered)) return const Color(0x1400FF41);
          return Colors.transparent;
        }),
        side: WidgetStateProperty.resolveWith((states) {
          return BorderSide(
            color: states.contains(WidgetState.hovered)
                ? colors.textPrimary
                : colors.borderColor,
            width: colors.borderWidth,
          );
        }),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: colors.textSecondary,
        highlightColor: colors.cardBgHover,
        hoverColor: colors.cardBgHover,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    // React .dialog-panel: black bg, bright green border, deep glow.
    dialogTheme: DialogThemeData(
      backgroundColor: colors.scaffoldBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(colors.borderRadius),
        side: BorderSide(color: colors.textPrimary, width: colors.borderWidth),
      ),
      titleTextStyle: mono.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: colors.textPrimary,
      ),
      contentTextStyle: mono.copyWith(fontSize: 14, color: colors.textPrimary),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.cardBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(colors.borderRadius)),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: colors.borderColor,
      thickness: colors.borderWidth > 1 ? colors.borderWidth : 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: colors.surfaceBg,
      contentTextStyle: mono.copyWith(fontSize: 14, color: colors.textPrimary),
      shape: RoundedRectangleBorder(borderRadius: radius),
      behavior: SnackBarBehavior.floating,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: colors.surfaceBg,
        borderRadius: radius,
      ),
      textStyle: mono.copyWith(fontSize: 12, color: colors.textPrimary),
      waitDuration: const Duration(seconds: 2),
    ),
  );
}

OutlineInputBorder _outlineBorder(Color color, double width, double radius) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: color, width: width),
  );
}
