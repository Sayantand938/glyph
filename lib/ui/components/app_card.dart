import 'package:material_ui/material_ui.dart';

import '../primitives/brutal_lift.dart';
import '../tokens.dart';

/// A neo-brutalist surface card: canvas fill, hairline outline, hard
/// offset shadow, no ink splash — the strict monochrome theme has no
/// gray for a ripple to tint with.
///
/// When [hoverLift] is non-null the card lifts up-left on hover while
/// the hard shadow stays put (BrutalLift cancels the lift against the
/// shadow offset, so the gap widens); null renders a static card.
/// The [MouseRegion] sits outside the lift transform so the hover
/// area stays on the card's layout bounds — otherwise the lift itself
/// would cause enter/exit flicker at the card's edge.
///
/// The tap stays on an [InkWell] for semantics and tests; [mouseCursor]
/// overrides its cursor (the InkWell default resolves to the basic
/// arrow on desktop).
class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.color,
    this.borderColor,
    this.borderWidth = AppTokens.borderThin,
    this.radius = AppTokens.radiusMd,
    this.hoverLift,
    this.baseOffset = AppTokens.shadowOffset,
    this.grayShadow = false,
    this.mouseCursor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Card fill; defaults to [ColorScheme.surfaceContainer].
  final Color? color;

  /// Outline color; defaults to [ColorScheme.outlineVariant].
  final Color? borderColor;
  final double borderWidth;
  final double radius;

  /// Hover lift in logical pixels (negative = up-left), or null for
  /// a static card that never moves.
  final double? hoverLift;

  /// Resting shadow offset; the hover offset grows to cancel the lift.
  final double baseOffset;

  /// Ink-filled cards cast the gray-tone shadow so it doesn't merge
  /// into the fill.
  final bool grayShadow;

  final MouseCursor? mouseCursor;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(widget.radius);

    final card = Material(
      color: widget.color ?? scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: widget.borderColor ?? scheme.outlineVariant,
          width: widget.borderWidth,
        ),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        mouseCursor: widget.mouseCursor,
        // No ripple, highlight or hover overlay — the strict
        // monochrome theme has no gray for them to tint with.
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        child: widget.child,
      ),
    );

    final hoverLift = widget.hoverLift;
    if (hoverLift == null) {
      return BrutalLift(
        lift: 0,
        baseOffset: widget.baseOffset,
        grayShadow: widget.grayShadow,
        radius: widget.radius,
        child: card,
      );
    }
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: BrutalLift(
        lift: _hover ? hoverLift : 0,
        baseOffset: widget.baseOffset,
        grayShadow: widget.grayShadow,
        radius: widget.radius,
        child: card,
      ),
    );
  }
}
