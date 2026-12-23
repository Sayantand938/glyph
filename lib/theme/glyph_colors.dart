import 'package:material_ui/material_ui.dart';

/// Glyph's monochromatic theme — pure black and white only, no gray tints.
/// Grays and accents get added later; every role below is #000000 or #FFFFFF.
abstract final class GlyphColors {
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);

  // Light scheme: white canvas, black ink.
  static const lightPrimary = black;
  static const lightOnPrimary = white;
  static const lightPrimaryContainer = white;
  static const lightOnPrimaryContainer = black;
  static const lightSecondary = black;
  static const lightOnSecondary = white;
  static const lightSecondaryContainer = white;
  static const lightOnSecondaryContainer = black;
  static const lightSurface = white;
  static const lightOnSurface = black;
  static const lightSurfaceContainer = white;
  static const lightSurfaceContainerHigh = white;
  static const lightSurfaceContainerHighest = white;
  static const lightOutline = black;
  static const lightOutlineVariant = black;
  static const lightError = black;
  static const lightOnError = white;

  // Dark scheme: black canvas, white ink.
  static const darkPrimary = white;
  static const darkOnPrimary = black;
  static const darkPrimaryContainer = black;
  static const darkOnPrimaryContainer = white;
  static const darkSecondary = white;
  static const darkOnSecondary = black;
  static const darkSecondaryContainer = black;
  static const darkOnSecondaryContainer = white;
  static const darkSurface = black;
  static const darkOnSurface = white;
  static const darkSurfaceContainer = black;
  static const darkSurfaceContainerHigh = black;
  static const darkSurfaceContainerHighest = black;
  static const darkOutline = white;
  static const darkOutlineVariant = white;
  static const darkError = white;
  static const darkOnError = black;
}
