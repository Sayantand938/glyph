import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// The shared neo-brutalist lift physics: the foreground translates
/// by [lift] logical pixels along both axes (negative = up-left on
/// hover, positive = down-right into the shadow on press) while the
/// hard offset shadow holds its absolute position — the shadow offset
/// cancels the lift (`baseOffset − lift`), so the gap between surface
/// and shadow widens as the surface rises and narrows as it sinks.
///
/// This widget is deliberately *controlled*: parents own the trigger
/// (hover, press or focus — they differ per widget) and pass the
/// target [lift]; BrutalLift owns only the animation and the shadow
/// geometry, which is the part that was hand-rolled — and got wrong —
/// in several places before this primitive existed.
///
/// Renders exactly one shadow-casting [Container]; interaction
/// geometry tests rely on that invariant.
class BrutalLift extends StatelessWidget {
  const BrutalLift({
    super.key,
    required this.lift,
    required this.child,
    this.baseOffset = AppTokens.shadowOffset,
    this.grayShadow = false,
    this.radius = AppTokens.radiusMd,
    this.background,
    this.duration = AppTokens.liftDuration,
    this.curve = AppTokens.liftCurve,
  });

  /// Target lift in logical pixels along both axes. Negative lifts
  /// the surface up-left (hover), positive sinks it down-right into
  /// the shadow (press). 0 is the resting position.
  final double lift;

  /// Resting shadow offset; the animated offset is
  /// `baseOffset − lift` so the shadow never moves on screen.
  final double baseOffset;

  /// Ink-filled surfaces cast the gray-tone shadow ([hardShadowGray])
  /// so it doesn't merge into the fill; canvas surfaces cast the
  /// solid ink shadow.
  final bool grayShadow;

  /// Corner radius of the shadow-casting container.
  final double radius;

  /// Optional opaque canvas paint on the shadow-casting container
  /// itself, so the offset shadow only peeks out at the edges instead
  /// of showing through a translucent fill. Null lets the child paint
  /// its own background.
  final Color? background;

  final Duration duration;
  final Curve curve;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: lift),
      duration: duration,
      curve: curve,
      builder: (context, value, child) {
        final offset = baseOffset - value;
        return Transform.translate(
          offset: Offset(value, value),
          child: Container(
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: grayShadow
                  ? hardShadowGray(scheme, offset: offset)
                  : hardShadow(scheme, offset: offset),
            ),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
