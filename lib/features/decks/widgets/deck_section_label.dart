import 'package:material_ui/material_ui.dart';

/// The uppercase caption over a labeled group on the deck info
/// screen — shared by the stat groups and the actions block so every
/// section reads the same.
class DeckSectionLabel extends StatelessWidget {
  const DeckSectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.32,
          color: scheme.onSurface,
        ),
      ),
    );
  }
}
