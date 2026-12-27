import 'package:material_ui/material_ui.dart';

/// Theme mode — only Terminal is supported.
enum AppThemeMode {
  terminal;

  String get label => 'Terminal';
  String get description => 'Retro green phosphor CRT';
  String get storageKey => 'terminal';
  static AppThemeMode fromStorageKey(String key) => AppThemeMode.terminal;
}

/// Theme-aware color palette for the Terminal theme.
///
/// Widgets access this via `context.themeColors` (see [AppThemeContext]
/// extension in app_theme_provider.dart).
class AppThemeColors {
  // ---- Backgrounds ----
  final Color scaffoldBg;
  final Color cardBg;
  final Color cardBgHover;
  final Color surfaceBg;
  final Color inputBg;

  // ---- Borders ----
  final Color borderColor;
  final Color borderColorFocused;
  final double borderWidth;
  final double borderRadius;
  final Color? inputBorderColor;

  // ---- Text ----
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textFaint;
  final Color textOnAccent;

  // ---- Accents ----
  final Color accentPrimary;
  final Color accentPrimaryHover;
  final Color accentSuccess;
  final Color accentSuccessHover;
  final Color accentWarning;
  final Color accentError;
  final Color accentErrorHover;

  // ---- Feedback colors ----
  final Color correctBg;
  final Color wrongBg;

  // ---- Interaction states ----
  // One tuned hover level (terminal_theme.dart) drives every interactive
  // fill — buttons, deck rows, icon buttons — so hovers cannot drift apart.
  // Solid tokens are rendered colors; *Overlay tokens are the translucent
  // equivalents for M3 state layers (they composite over surfaceBg to the
  // same rendered color).
  final Color hoverFill;
  final Color pressedFill;
  final Color hoverBorder;
  final List<BoxShadow> hoverShadow;
  final Color hoverOverlay;
  final Color pressedOverlay;
  final Color selectedFill;

  // ---- Shadows ----
  final List<BoxShadow> cardShadow;

  const AppThemeColors({
    required this.scaffoldBg,
    required this.cardBg,
    required this.cardBgHover,
    required this.surfaceBg,
    required this.inputBg,
    required this.borderColor,
    required this.borderColorFocused,
    required this.borderWidth,
    required this.borderRadius,
    this.inputBorderColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textFaint,
    required this.textOnAccent,
    required this.accentPrimary,
    required this.accentPrimaryHover,
    required this.accentSuccess,
    required this.accentSuccessHover,
    required this.accentWarning,
    required this.accentError,
    required this.accentErrorHover,
    required this.correctBg,
    required this.wrongBg,
    required this.hoverFill,
    required this.pressedFill,
    required this.hoverBorder,
    required this.hoverShadow,
    required this.hoverOverlay,
    required this.pressedOverlay,
    required this.selectedFill,
    required this.cardShadow,
  });
}
