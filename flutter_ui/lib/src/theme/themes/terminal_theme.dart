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
///
/// NOTE: terminalThemeColors is a top-level final, so edits to this file —
/// including _hoverGreen/_pressedGreen retunes — need a hot RESTART (R),
/// not a hot reload (r), to take effect.

// ---- Interaction states -------------------------------------------------
// ONE tuned level drives every hover/pressed fill in the app. _hoverGreen
// and _pressedGreen are the green channel of the *rendered* fill; the solid
// tokens (deck rows, icon buttons) and the translucent M3 overlay tokens
// (content buttons) all derive from them, so the two can never drift apart.
// To retune the hover look, change these two numbers — nowhere else.
const _hoverGreen = 0x60; // 96 -> rendered ~rgb(0,96,20)
const _pressedGreen = 0x6E; // 110 -> rendered ~rgb(0,110,24)

const _surface = Color(0xFF001A00); // --term-surface

/// Translucent #00FF41 that composites to green channel [green] over [base].
Color _greenOverlay(int green, Color base) {
  final baseGreen = (base.g * 255.0).round();
  final alpha =
      ((green - baseGreen) / (255 - baseGreen)).clamp(0.0, 1.0).toDouble();
  return Color.fromRGBO(0, 255, 65, alpha);
}

final _hoverOverlay = _greenOverlay(_hoverGreen, _surface);
final _pressedOverlay = _greenOverlay(_pressedGreen, _surface);

final terminalThemeColors = AppThemeColors(
  // Backgrounds
  scaffoldBg: const Color(0xFF000000), // --term-bg
  cardBg: const Color(0xFF001A00), // --term-surface
  cardBgHover: const Color(0xFF003300), // slightly brighter green surface
  surfaceBg: _surface, // --term-surface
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

  // Interaction states — all derived from _hoverGreen/_pressedGreen above
  hoverFill: Color.alphaBlend(_hoverOverlay, _surface),
  pressedFill: Color.alphaBlend(_pressedOverlay, _surface),
  hoverBorder: const Color(0xFF00FF41), // --term-green
  hoverShadow: const [BoxShadow(color: Color(0x4D00FF41), blurRadius: 12)],
  hoverOverlay: _hoverOverlay,
  pressedOverlay: _pressedOverlay,
  selectedFill: const Color(0x1A00FF41), // green at ~10% alpha

  // Shadows — subtle green glow
  cardShadow: const [
    BoxShadow(
      color: Color(0x1A00FF41), // green glow at ~10%
      blurRadius: 8,
      offset: Offset(0, 0),
    ),
  ],
);
