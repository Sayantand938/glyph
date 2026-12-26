import 'package:material_ui/material_ui.dart';

import '../app_theme_colors.dart';

/// Terminal theme — green phosphor CRT, scanlines, monospace, zero radius.
///
/// Ported from React: react_ui/src/styles/themes/terminal.css + terminal-components.css
///
/// CSS variables:
///   --term-green: #00FF41
///   --term-dim: #00CC33
///   --term-dark: #003B00
///   --term-bg: #000000
///   --term-surface: #001A00
///   --term-red: #FF3333
final terminalThemeColors = AppThemeColors(
  // Backgrounds
  scaffoldBg: const Color(0xFF000000), // --term-bg
  cardBg: const Color(0xFF001A00), // --term-surface
  cardBgHover: const Color(0xFF003300), // slightly brighter green surface
  surfaceBg: const Color(0xFF001A00), // --term-surface
  inputBg: const Color(0xFF001A00), // --term-surface

  // Borders
  borderColor: const Color(0xFF003B00), // --term-dark
  borderColorFocused: const Color(0xFF00FF41), // --term-green
  borderWidth: 1.0,
  borderRadius: 0.0,
  // Input borders are more subtle in React's Terminal theme — Flutter
  // renders 1px borders more prominently, so we soften with reduced opacity.
  inputBorderColor: const Color(0x66003B00), // --term-dark at 40% opacity

  // Text — green phosphor
  textPrimary: const Color(0xFF00FF41), // --term-green
  textSecondary: const Color(0xFF00CC33), // --term-dim
  textMuted: const Color(0xFF00CC33), // --term-dim
  textFaint: const Color(0xFF003B00), // --term-dark
  textOnAccent: const Color(0xFF000000), // black on bright green

  // Accents — monochrome green theme
  accentPrimary: const Color(0xFF00FF41), // --term-green
  accentPrimaryHover: const Color(0xFF00CC33), // --term-dim
  accentSuccess: const Color(0xFF00FF41), // --term-green
  accentSuccessHover: const Color(0xFF00CC33), // --term-dim
  accentWarning: const Color(0xFF00FF41), // monochrome green
  accentError: const Color(0xFFFF3333), // --term-red
  accentErrorHover: const Color(0xFFFF3333), // --term-red

  // Feedback
  correctBg: const Color(0x1F00FF41), // green at ~12% alpha
  wrongBg: const Color(0x14FF3333), // red at ~8% alpha

  // Shadows — subtle green glow
  cardShadow: const [
    BoxShadow(
      color: Color(0x1A00FF41), // green glow at ~10%
      blurRadius: 8,
      offset: Offset(0, 0),
    ),
  ],
);
