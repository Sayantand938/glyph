import 'package:material_ui/material_ui.dart';

/// Glyph UI design tokens — the single source of truth for the
/// neo-brutalist style constants shared by every [lib/ui] component
/// and feature screen.
///
/// This file (with the rest of [lib/ui]) is deliberately
/// self-contained: it imports nothing from [lib/features],
/// [lib/theme] or glyph_core, so the whole folder can be lifted into
/// a standalone SDK package for reuse in other apps. Components read
/// colors from the ambient [ColorScheme] (any monochrome scheme
/// works); everything geometric lives here.
abstract final class AppTokens {
  /// Corner radii. Brutalist surfaces are nearly square.
  static const double radiusSm = 3;
  static const double radiusMd = 4;
  static const double radiusLg = 6;

  /// Hard offset shadow geometry: solid ink, zero blur, offset by
  /// [shadowOffset] down-right.
  static const double shadowOffset = 4;

  /// Interaction physics: surfaces lift [hoverLift] px up-left on
  /// hover and sink [pressLift] px down-right into the shadow while
  /// pressed. The shadow's absolute position never changes — the
  /// offset cancels the lift (see [hardShadow] and BrutalLift).
  static const double hoverLift = -1;
  static const double pressLift = 2;
  static const Duration liftDuration = Duration(milliseconds: 120);
  static const Curve liftCurve = Curves.easeOut;

  /// Border widths: hairline outlines and heavy (selected/focus)
  /// outlines.
  static const double borderThin = 1;
  static const double borderHeavy = 2;
}

/// Neo-brutalist hard offset shadow: solid ink, zero blur.
/// Black on light, white on dark — strict two-color. [offset] defaults
/// to [AppTokens.shadowOffset]; interactive surfaces keep the shadow's
/// absolute position fixed on hover/focus by cancelling their lift
/// against [offset]. [color] overrides the ink; ink-filled surfaces
/// should use [hardShadowGray] instead so the shadow doesn't merge
/// into the fill.
List<BoxShadow> hardShadow(
  ColorScheme scheme, {
  double offset = AppTokens.shadowOffset,
  Color? color,
}) => [
  BoxShadow(
    color: color ?? scheme.onSurface,
    offset: Offset(offset, offset),
    blurRadius: 0,
    spreadRadius: 0,
  ),
];

/// Gray-tone hard shadow for ink-filled surfaces ([ColorScheme.primary]
/// fills — primary buttons, the correct-answer preview): the ink at 50%
/// alpha reads as a medium gray on both themes, so the shadow stays
/// distinct from the fill instead of merging into it. Canvas-filled
/// surfaces use [hardShadow] with the solid ink.
List<BoxShadow> hardShadowGray(
  ColorScheme scheme, {
  double offset = AppTokens.shadowOffset,
}) => hardShadow(
  scheme,
  offset: offset,
  color: scheme.onSurface.withValues(alpha: 0.5),
);
