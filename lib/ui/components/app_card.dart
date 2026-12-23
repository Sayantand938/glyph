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
/// When the card is tappable ([onTap] non-null) it also sinks
/// down-right into its shadow while pressed, matching [AppButton]'s
/// press feedback. Press takes priority over hover.
///
/// The [MouseRegion] sits outside the lift transform so the hover
/// area stays on the card's layout bounds — otherwise the lift itself
/// would cause enter/exit flicker at the card's edge. Press is
/// observed through a raw [Listener] inside the MouseRegion, which
/// never competes with the InkWell's own gestures — the tap stays on
/// the InkWell for semantics and tests.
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
    this.pressLift = AppTokens.pressLift,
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
  /// a static card that never moves on hover.
  final double? hoverLift;

  /// Press lift in logical pixels (positive = down-right into the
  /// shadow), or null to disable press feedback. Only applies when
  /// [onTap] is non-null.
  final double? pressLift;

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
  bool _press = false;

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
    final pressLift = widget.pressLift;
    final interactive = widget.onTap != null || widget.onLongPress != null;

    // Static card: no hover, no press.
    if (hoverLift == null && (!interactive || pressLift == null)) {
      return BrutalLift(
        lift: 0,
        baseOffset: widget.baseOffset,
        grayShadow: widget.grayShadow,
        radius: widget.radius,
        child: card,
      );
    }

    final targetLift = _press && interactive && pressLift != null
        ? pressLift
        : (_hover && hoverLift != null ? hoverLift : 0.0);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _press = false;
      }),
      child: Listener(
        onPointerDown: (_) {
          if (interactive && pressLift != null) {
            setState(() => _press = true);
          }
        },
        onPointerUp: (_) => setState(() => _press = false),
        onPointerCancel: (_) => setState(() => _press = false),
        child: BrutalLift(
          lift: targetLift,
          baseOffset: widget.baseOffset,
          grayShadow: widget.grayShadow,
          radius: widget.radius,
          child: card,
        ),
      ),
    );
  }
}
