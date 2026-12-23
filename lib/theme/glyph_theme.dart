import 'package:material_ui/material_ui.dart';

import 'glyph_colors.dart';

/// Glyph's monochrome theme: the [ColorScheme] roles plus component
/// theme defaults (touch-target floors, no ink splash, input borders).
///
/// Style constants and the hard-shadow helpers live in
/// `lib/ui/tokens.dart` ([AppTokens], [hardShadow], [hardShadowGray])
/// so the UI kit stays self-contained and SDK-portable.

ThemeData buildGlyphTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: dark ? GlyphColors.darkPrimary : GlyphColors.lightPrimary,
    onPrimary: dark ? GlyphColors.darkOnPrimary : GlyphColors.lightOnPrimary,
    primaryContainer: dark
        ? GlyphColors.darkPrimaryContainer
        : GlyphColors.lightPrimaryContainer,
    onPrimaryContainer: dark
        ? GlyphColors.darkOnPrimaryContainer
        : GlyphColors.lightOnPrimaryContainer,
    secondary: dark ? GlyphColors.darkSecondary : GlyphColors.lightSecondary,
    onSecondary: dark
        ? GlyphColors.darkOnSecondary
        : GlyphColors.lightOnSecondary,
    secondaryContainer: dark
        ? GlyphColors.darkSecondaryContainer
        : GlyphColors.lightSecondaryContainer,
    onSecondaryContainer: dark
        ? GlyphColors.darkOnSecondaryContainer
        : GlyphColors.lightOnSecondaryContainer,
    tertiary: dark ? GlyphColors.darkSecondary : GlyphColors.lightSecondary,
    onTertiary: dark
        ? GlyphColors.darkOnSecondary
        : GlyphColors.lightOnSecondary,
    tertiaryContainer: dark
        ? GlyphColors.darkSecondaryContainer
        : GlyphColors.lightSecondaryContainer,
    onTertiaryContainer: dark
        ? GlyphColors.darkOnSecondaryContainer
        : GlyphColors.lightOnSecondaryContainer,
    error: dark ? GlyphColors.darkError : GlyphColors.lightError,
    onError: dark ? GlyphColors.darkOnError : GlyphColors.lightOnError,
    surface: dark ? GlyphColors.darkSurface : GlyphColors.lightSurface,
    onSurface: dark ? GlyphColors.darkOnSurface : GlyphColors.lightOnSurface,
    surfaceContainer: dark
        ? GlyphColors.darkSurfaceContainer
        : GlyphColors.lightSurfaceContainer,
    surfaceContainerHigh: dark
        ? GlyphColors.darkSurfaceContainerHigh
        : GlyphColors.lightSurfaceContainerHigh,
    surfaceContainerHighest: dark
        ? GlyphColors.darkSurfaceContainerHighest
        : GlyphColors.lightSurfaceContainerHighest,
    outline: dark ? GlyphColors.darkOutline : GlyphColors.lightOutline,
    outlineVariant: dark
        ? GlyphColors.darkOutlineVariant
        : GlyphColors.lightOutlineVariant,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'JetBrains Mono',
    scaffoldBackgroundColor: scheme.surface,
    // Tooltips wait 2s of hover before appearing (the default is
    // instant, which made them feel stuck to the trigger) and sit
    // further from it (default vertical offset is 24).
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(seconds: 2),
      verticalOffset: 40,
    ),
    // Root-level splash killer: every InkWell/InkResponse that doesn't
    // explicitly set a splashFactory inherits this — including
    // PopupMenuItem internals, which render in a separate popup route
    // and can't be reached by per-widget Theme wrapping. The strict
    // monochrome theme has no gray for a ripple to tint with.
    splashFactory: NoSplash.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      hintStyle: TextStyle(color: scheme.onSurface.withValues(alpha: 0.55)),
      prefixIconColor: scheme.onSurface.withValues(alpha: 0.55),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: scheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: scheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: scheme.onSurface, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    ),
    // Touch-target floor: every interactive control is at least 48dp
    // in both dimensions (responsive-audit requirement). Dense dialog
    // buttons grow from the material_ui 32dp default to 48dp.
    // No ink splash on any button: the strict monochrome theme has no
    // gray for a ripple to tint with (same rule as the cards).
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        fixedSize: const Size(48, 48),
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        splashFactory: NoSplash.splashFactory,
      ),
    ),
  );
}
