import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';
import '../../../ui/ui.dart';

/// Bulk actions popup shown in the browse header when cards are
/// selected: suspend, unsuspend, flag changes, and delete.
///
/// Reports the chosen action string back via [onSelected]: 'suspend',
/// 'unsuspend', 'delete', or `flag_<name>`.
class BrowseBulkMenu extends StatelessWidget {
  const BrowseBulkMenu({
    super.key,
    required this.selectedCount,
    required this.onSelected,
  });

  final int selectedCount;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      tooltip: '$selectedCount selected — bulk actions',
      onSelected: onSelected,
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'suspend',
          child: AppMenuLabel(
            icon: Icons.pause_circle_outline,
            label: 'Suspend',
          ),
        ),
        const PopupMenuItem(
          value: 'unsuspend',
          child: AppMenuLabel(
            icon: Icons.play_circle_outline,
            label: 'Unsuspend',
          ),
        ),
        const PopupMenuDivider(),
        for (final flag in CardFlag.values)
          PopupMenuItem(
            value: 'flag_${flag.name}',
            child: Row(
              children: [
                FlagBadge(flag: flag),
                const SizedBox(width: 8),
                Text('Flag: ${flagLabel(flag)}'),
              ],
            ),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'delete',
          child: AppMenuLabel(icon: Icons.delete_outline, label: 'Delete'),
        ),
      ],
    );
  }
}
