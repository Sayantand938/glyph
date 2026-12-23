import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';
import '../../../ui/ui.dart';

/// Per-card actions menu in browse results: edit, delete,
/// suspend/unsuspend, and set flag. Reports the chosen action string
/// back to the screen via [onSelected].
class BrowseRowMenu extends StatelessWidget {
  const BrowseRowMenu({
    super.key,
    required this.browseNote,
    required this.onSelected,
  });

  final BrowseNote browseNote;

  /// Called with the action id: 'edit', 'delete', 'toggle_suspend',
  /// or `flag_<name>`.
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      tooltip: 'Card actions',
      onSelected: onSelected,
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'edit',
          child: AppMenuLabel(icon: Icons.edit_outlined, label: 'Edit'),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: AppMenuLabel(icon: Icons.delete_outline, label: 'Delete'),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'toggle_suspend',
          child: AppMenuLabel(
            icon: browseNote.suspended
                ? Icons.play_circle_outline
                : Icons.pause_circle_outline,
            label: browseNote.suspended ? 'Unsuspend' : 'Suspend',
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
                if (browseNote.flag == flag) ...[
                  const Spacer(),
                  const Icon(Icons.check, size: 16),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
