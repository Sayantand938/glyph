import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A 40×40 bordered square icon button per the app's comp topbars
/// (deck info, browse, note editor). Explicit click cursor — button
/// defaults resolve to the basic arrow on desktop. Hover inverts the
/// button to solid ink with a canvas icon, the same feedback as the
/// home search bar's clear button.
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
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  /// Defaults to a muted ink border.
  final Color? borderColor;

  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final canvas = scheme.surface;
    final inverted = _hovered;

    return Semantics(
      button: true,
      label: widget.tooltip,
      onTap: widget.onTap,
      child: Tooltip(
        message: widget.tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: inverted ? ink : canvas,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(
                  color: inverted
                      ? ink
                      : (widget.borderColor ?? ink.withValues(alpha: 0.35)),
                ),
              ),
              child: Icon(
                widget.icon,
                size: 18,
                color: inverted ? canvas : ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
