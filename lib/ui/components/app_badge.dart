import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A small monochrome badge: a bordered square carrying a short
/// label (a flag initial, a count, a status letter). The strict
/// monochrome rule distinguishes badges by letter and label, never
/// by hue.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.color,
  });

  /// The badge text — keep it to one or two characters.
  final String label;

  /// Border and text color; defaults to the scheme's ink
  /// ([ColorScheme.onSurface]).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final ink = color ?? scheme.onSurface;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        border: Border.all(color: ink),
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: ink,
          height: 1,
        ),
      ),
    );
  }
}
