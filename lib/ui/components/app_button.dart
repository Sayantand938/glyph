import 'package:material_ui/material_ui.dart';

import '../primitives/brutal_lift.dart';
import '../tokens.dart';

/// A neo-brutalist action button with the app's hover + press
/// feedback: the button lifts 1px up-left on hover and sinks 2px
/// down-right into its shadow while pressed. The hard shadow stays
/// put throughout — BrutalLift cancels the lift against the shadow
/// offset, so its absolute position never changes.
///
/// The wrapper carries an opaque canvas background so the offset
/// shadow only peeks out at the edges instead of showing through a
/// translucent fill (the danger button). Press/hover are observed
/// through a raw [Listener] and [MouseRegion], which never compete
/// with the FilledButton's own gestures — the tap stays on the button
/// for semantics and tests.
///
/// [primary] fills with [ColorScheme.primary] and casts the gray-tone
/// shadow (a solid ink shadow would merge into the ink fill);
/// otherwise the button is canvas with an ink border (ghost).
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconSize = 16,
    this.height = 48,
    this.primary = false,
    this.background,
    this.foreground,
    this.borderColor,
    this.borderWidth = AppTokens.borderThin,
    this.fontSize = 14,
    this.fontWeight = FontWeight.w600,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double iconSize;
  final double height;

  final bool primary;
  final Color? background;
  final Color? foreground;
  final Color? borderColor;
  final double borderWidth;
  final double fontSize;
  final FontWeight fontWeight;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _hover = false;
  bool _press = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;

    final primary = widget.primary;
    final background =
        widget.background ?? (primary ? scheme.primary : scheme.surface);
    final foreground = widget.foreground ?? (primary ? scheme.onPrimary : ink);
    final borderColor = widget.borderColor ?? ink;

    final targetLift = _press
        ? AppTokens.pressLift
        : (_hover ? AppTokens.hoverLift : 0.0);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _press = false;
      }),
      child: Listener(
        onPointerDown: (_) => setState(() => _press = true),
        onPointerUp: (_) => setState(() => _press = false),
        onPointerCancel: (_) => setState(() => _press = false),
        child: BrutalLift(
          lift: targetLift,
          grayShadow: primary,
          background: scheme.surface,
          child: SizedBox(
            height: widget.height,
            child: FilledButton(
              onPressed: widget.onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: background,
                foregroundColor: foreground,
                enabledMouseCursor: SystemMouseCursors.click,
                splashFactory: NoSplash.splashFactory,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  side: primary
                      ? BorderSide.none
                      : BorderSide(
                          color: borderColor,
                          width: widget.borderWidth,
                        ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, size: widget.iconSize),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.fontSize,
                        fontWeight: widget.fontWeight,
                        letterSpacing: 0.02 * widget.fontSize,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
