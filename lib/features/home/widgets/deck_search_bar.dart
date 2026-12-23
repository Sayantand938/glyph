import 'package:material_ui/material_ui.dart';

/// Search field with an inline icon-only add button on wide (desktop/web)
/// layouts; compact layouts keep the FAB instead.
///
/// Follows the neo-brutalist toolbar comp: 52px tall, 2px ink border,
/// 6px radius, and a solid 5px hard shadow that stays put while the
/// field lifts 1px up-left on focus. An inline clear (×) button
/// appears while the field has text. The add button carries a
/// gray-tone shadow (a solid translucent-ink box offset 5px behind
/// it), lifts 1px on hover and presses 4px into the shadow when
/// tapped. "Ink" is the comp's white — [ColorScheme.onSurface], which
/// is white in dark mode and black in light mode.
class DeckSearchBar extends StatefulWidget {
  const DeckSearchBar({
    super.key,
    required this.isWide,
    required this.onAdd,
    this.onChanged,
  });

  final bool isWide;
  final VoidCallback onAdd;

  /// Called with the current query on every edit and on clear.
  final ValueChanged<String>? onChanged;

  @override
  State<DeckSearchBar> createState() => _DeckSearchBarState();
}

class _DeckSearchBarState extends State<DeckSearchBar> {
  static const _height = 52.0;
  static const _radius = 6.0;

  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    setState(() => _focused = _focusNode.hasFocus);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final muted = ink.withValues(alpha: 0.55);
    final subtle = ink.withValues(alpha: 0.35);

    // Focus lift: the field moves 1px up-left while the hard shadow
    // stays put — the shadow offset cancels the lift.
    final targetLift = _focused ? -1.0 : 0.0;

    return Row(
      children: [
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: targetLift),
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            builder: (context, lift, child) {
              // The shadow offset cancels the lift, so the shadow
              // holds its absolute position while the field moves.
              return Transform.translate(
                offset: Offset(lift, lift),
                child: Container(
                  key: const Key('deck-search-box'),
                  height: _height,
                  padding: const EdgeInsets.only(left: 18, right: 12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(_radius),
                    border: Border.all(color: ink, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: ink,
                        offset: Offset(5 - lift, 5 - lift),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: child,
                ),
              );
            },
            child: Row(
              children: [
                Icon(Icons.search, size: 18, color: muted),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    onChanged: widget.onChanged,
                    style: TextStyle(color: ink, fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Search',
                      hintStyle: TextStyle(color: muted, fontSize: 15),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller,
                  builder: (context, value, _) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return _ClearButton(
                      ink: ink,
                      canvas: scheme.surface,
                      muted: muted,
                      subtle: subtle,
                      onTap: _clear,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        if (widget.isWide) ...[
          const SizedBox(width: 16),
          _AddButton(ink: ink, canvas: scheme.surface, onAdd: widget.onAdd),
        ],
      ],
    );
  }
}

/// The inline clear (×) button: a small outlined square that inverts
/// to solid ink on hover and scales down slightly while pressed.
class _ClearButton extends StatefulWidget {
  const _ClearButton({
    required this.ink,
    required this.canvas,
    required this.muted,
    required this.subtle,
    required this.onTap,
  });

  final Color ink;
  final Color canvas;
  final Color muted;
  final Color subtle;
  final VoidCallback onTap;

  @override
  State<_ClearButton> createState() => _ClearButtonState();
}

class _ClearButtonState extends State<_ClearButton> {
  bool _hover = false;
  bool _press = false;

  @override
  Widget build(BuildContext context) {
    final inverted = _hover;
    return Semantics(
      button: true,
      label: 'Clear search',
      onTap: widget.onTap,
      child: Tooltip(
        message: 'Clear search',
        child: MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTapDown: (_) => setState(() => _press = true),
            onTapUp: (_) => setState(() => _press = false),
            onTapCancel: () => setState(() => _press = false),
            onTap: widget.onTap,
            child: Transform.scale(
              scale: _press ? 0.94 : 1.0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: inverted ? widget.ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: inverted ? widget.ink : widget.subtle,
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.close,
                  size: 14,
                  color: inverted ? widget.canvas : widget.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The square add button with a gray-tone shadow: a solid translucent
/// ink box offset 5px behind the button (ink at 50% alpha reads as a
/// medium gray on both themes). The button lifts 1px on hover and
/// presses 4px down-right into the shadow while tapped.
class _AddButton extends StatefulWidget {
  const _AddButton({
    required this.ink,
    required this.canvas,
    required this.onAdd,
  });

  final Color ink;
  final Color canvas;
  final VoidCallback onAdd;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> {
  static const _size = 52.0;

  bool _hover = false;
  bool _press = false;

  @override
  Widget build(BuildContext context) {
    final offset = _press ? 4.0 : (_hover ? -1.0 : 0.0);
    return Semantics(
      button: true,
      label: 'Add',
      onTap: widget.onAdd,
      child: Tooltip(
        message: 'Add',
        child: MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTapDown: (_) => setState(() => _press = true),
            onTapUp: (_) => setState(() => _press = false),
            onTapCancel: () => setState(() => _press = false),
            onTap: widget.onAdd,
            child: SizedBox(
              key: const Key('deck-add-button'),
              width: _size,
              height: _size,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Gray-tone shadow — a solid translucent-ink box,
                  // not an outline. Static; the button moves over it.
                  Positioned(
                    left: 5,
                    top: 5,
                    child: IgnorePointer(
                      child: Container(
                        key: const Key('deck-add-shadow'),
                        width: _size,
                        height: _size,
                        decoration: BoxDecoration(
                          color: widget.ink.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(offset, offset),
                    child: Container(
                      width: _size,
                      height: _size,
                      decoration: BoxDecoration(
                        color: widget.ink,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: widget.ink, width: 2),
                      ),
                      child: Icon(Icons.add, size: 22, color: widget.canvas),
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
