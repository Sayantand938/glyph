import 'package:material_ui/material_ui.dart';

/// A bare clear (×) icon button for input suffixes and inline toolbars.
/// No border, no background — just the icon. Inverts to full ink on
/// hover, scales down slightly while pressed.
///
/// The tap stays on a [GestureDetector] wrapped in [Semantics] so
/// assistive tech and tests see a real button; the [Tooltip] carries
/// the visible-on-hover label.
class AppClearButton extends StatefulWidget {
  const AppClearButton({
    super.key,
    required this.onTap,
    this.tooltip = 'Clear',
    this.size = 24,
    this.iconSize = 16,
  });

  final VoidCallback onTap;
  final String tooltip;
  final double size;
  final double iconSize;

  @override
  State<AppClearButton> createState() => _AppClearButtonState();
}

class _AppClearButtonState extends State<AppClearButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;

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
              scale: _pressed ? 0.85 : 1.0,
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Icon(
                  Icons.close,
                  size: widget.iconSize,
                  color: _hovered ? ink : ink.withValues(alpha: 0.55),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
