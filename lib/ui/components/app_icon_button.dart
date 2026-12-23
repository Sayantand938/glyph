import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A 48×48 icon button per the app's comp topbars (deck info,
/// browse, note editor). Sized to the 48dp touch-target floor.
/// Explicit click cursor — button defaults resolve to the basic
/// arrow on desktop.
///
/// Two modes:
/// - `bordered: true` (default): bordered square; hover inverts to
///   solid ink with a canvas icon.
/// - `bordered: false`: bare icon, no border, no background — hover
///   brightens the icon to full ink, press scales 0.85 (same
///   physics as the AppClearButton). Used for back/close navigation.
///
/// The tap stays on a [GestureDetector] wrapped in [Semantics] (button
/// role + label + onTap) so assistive tech and tests see a real
/// button; the [Tooltip] carries the visible-on-hover label.
class AppIconButton extends StatefulWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.borderColor,
    this.bordered = true,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  /// Defaults to a muted ink border. Only used when [bordered].
  final Color? borderColor;

  /// Whether to draw the bordered square. `false` renders a bare
  /// icon (no border, no background).
  final bool bordered;

  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final canvas = scheme.surface;

    return Semantics(
      button: true,
      label: widget.tooltip,
      onTap: widget.onTap,
      child: Tooltip(
        message: widget.tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() {
            _hovered = false;
            _pressed = false;
          }),
          child: GestureDetector(
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onTap: widget.onTap,
            child: Transform.scale(
              scale: widget.bordered ? 1.0 : (_pressed ? 0.85 : 1.0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                width: 48,
                height: 48,
                decoration: widget.bordered
                    ? BoxDecoration(
                        color: _hovered ? ink : canvas,
                        borderRadius:
                            BorderRadius.circular(AppTokens.radiusMd),
                        border: Border.all(
                          color: _hovered
                              ? ink
                              : (widget.borderColor ??
                                  ink.withValues(alpha: 0.35)),
                        ),
                      )
                    : null,
                child: Icon(
                  widget.icon,
                  size: 18,
                  color: widget.bordered
                      ? (_hovered ? canvas : ink)
                      : (_hovered ? ink : ink.withValues(alpha: 0.55)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
