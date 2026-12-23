// Intentional: this adapter exists precisely to serve third-party
// packages built against package:flutter/material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as flt;
import 'package:material_ui/material_ui.dart';

/// Adapter for third-party packages built against
/// `package:flutter/material` (flutter_markdown_plus, flutter_math_fork).
///
/// Glyph uses `material_ui` — Flutter's official split of the material
/// library — which is API-identical to `package:flutter/material` but a
/// DISTINCT type hierarchy. A flutter/material widget dropped into a
/// material_ui tree finds no flutter/material [Theme] ancestor and
/// falls back to the default blue Material theme.
///
/// Wrapping such widgets in [FlutterMaterialScope] gives them a
/// monochrome flutter/material [ThemeData] mapped from the app's
/// current color scheme, so markdown and math render in Glyph's
/// palette. Colors and TextStyles are shared dart:ui/painting types
/// across both hierarchies, so they map directly.
///
/// Limitation: flutter/material widgets that require
/// MaterialLocalizations (e.g. task-list checkboxes in markdown) are
/// not supported — Glyph note content does not use them.
class FlutterMaterialScope extends StatelessWidget {
  const FlutterMaterialScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    final base = brightness == Brightness.dark
        ? flt.ColorScheme.dark()
        : flt.ColorScheme.light();
    final fltScheme = base.copyWith(
      primary: scheme.primary,
      onPrimary: scheme.onPrimary,
      surface: scheme.surface,
      onSurface: scheme.onSurface,
      outline: scheme.outline,
      outlineVariant: scheme.outlineVariant,
      surfaceContainer: scheme.surfaceContainer,
      surfaceContainerHighest: scheme.surfaceContainerHighest,
      error: scheme.error,
      onError: scheme.onError,
    );

    return flt.Theme(
      data: flt.ThemeData(
        brightness: brightness,
        colorScheme: fltScheme,
        fontFamily: 'JetBrains Mono',
        scaffoldBackgroundColor: scheme.surface,
        // Match the app's root theme: no ink splash anywhere, including
        // inside third-party flutter/material widgets (markdown, math).
        // Without this, their internal InkWells fall back to the default
        // blue Material ripple — the same bug class as PopupMenuItem.
        splashFactory: flt.NoSplash.splashFactory,
        // Same tooltip behavior as the root theme (see glyph_theme.dart):
        // 2s hover delay, extra distance from the trigger.
        tooltipTheme: const flt.TooltipThemeData(
          waitDuration: Duration(seconds: 2),
          verticalOffset: 40,
        ),
      ),
      child: child,
    );
  }
}
