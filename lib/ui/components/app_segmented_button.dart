import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// Themed [SegmentedButton] — the kit wrapper for segmented
/// selection controls.
///
/// Internalizes the app's neo-brutalist styling so callers only
/// pass [segments], [selected] and [onSelectionChanged]:
/// selected segment fills with [ColorScheme.primary] /
/// [ColorScheme.onPrimary], the rest is canvas with an ink outline,
/// corners follow [AppTokens.radiusMd], and splashes are disabled
/// (NoSplash) to match the kit's crisp feedback.
class AppSegmentedButton<T> extends StatelessWidget {
  const AppSegmentedButton({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelectionChanged,
  });

  final List<ButtonSegment<T>> segments;
  final Set<T> selected;
  final ValueChanged<Set<T>> onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SegmentedButton<T>(
      segments: segments,
      selected: selected,
      onSelectionChanged: onSelectionChanged,
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: scheme.primary,
        selectedForegroundColor: scheme.onPrimary,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        splashFactory: NoSplash.splashFactory,
        side: BorderSide(color: scheme.outline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        ),
      ),
    );
  }
}
