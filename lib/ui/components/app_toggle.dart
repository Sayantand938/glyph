import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// One segment of an [AppToggle].
class AppToggleOption<T> {
  const AppToggleOption({required this.label, required this.value});

  final String label;
  final T value;
}

/// A segmented toggle in the app's visual language: an ink-bordered
/// track ([AppTokens.radiusMd] radius, 3px padding) with one segment
/// per [AppToggleOption]. The selected segment is inverted to solid
/// ink with canvas text; unselected segments are transparent with
/// ink text at 0.55 alpha and a faint ink wash on hover.
///
/// Feature screens just pass labels/values — all styling lives here.
///
/// Usage:
///   `AppToggle<bool>(`
///   `  options: const [`
///   `    AppToggleOption(label: 'Edit', value: false),`
///   `    AppToggleOption(label: 'Preview', value: true),`
///   `  ],`
///   `  selected: _previewMode,`
///   `  onChanged: (v) => setState(() => _previewMode = v),`
///   `)`
class AppToggle<T> extends StatelessWidget {
  const AppToggle({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<AppToggleOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: ink),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, option) in options.indexed) ...[
            if (i > 0) const SizedBox(width: 3),
            _AppToggleSegment<T>(
              option: option,
              active: option.value == selected,
              onTap: () => onChanged(option.value),
            ),
          ],
        ],
      ),
    );
  }
}

/// One segment of [AppToggle]: inverted (solid ink) while active,
/// with a faint ink wash on hover otherwise.
class _AppToggleSegment<T> extends StatefulWidget {
  const _AppToggleSegment({
    required this.option,
    required this.active,
    required this.onTap,
  });

  final AppToggleOption<T> option;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_AppToggleSegment<T>> createState() => _AppToggleSegmentState<T>();
}

class _AppToggleSegmentState<T> extends State<_AppToggleSegment<T>> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final canvas = scheme.surface;
    final active = widget.active;

    return Semantics(
      button: true,
      label: widget.option.label,
      selected: active,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: active
                  ? ink
                  : (_hovered ? ink.withValues(alpha: 0.12) : Colors.transparent),
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Text(
              widget.option.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color: active ? canvas : ink.withValues(alpha: 0.55),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
