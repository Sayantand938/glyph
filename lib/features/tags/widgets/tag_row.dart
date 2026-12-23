import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';

/// One row in the tag list: name, note count, and the actions menu
/// (rename / merge / delete).
class TagRow extends StatelessWidget {
  const TagRow({
    super.key,
    required this.tag,
    required this.onRename,
    required this.onMerge,
    required this.onDelete,
  });

  final TagInfo tag;
  final VoidCallback onRename;
  final VoidCallback onMerge;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              tag.name,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          Text(
            '${tag.noteCount} note${tag.noteCount == 1 ? '' : 's'}',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Tag actions',
            onSelected: (action) {
              switch (action) {
                case 'rename':
                  onRename();
                case 'merge':
                  onMerge();
                case 'delete':
                  onDelete();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'rename',
                child: AppMenuLabel(icon: Icons.edit_outlined, label: 'Rename'),
              ),
              const PopupMenuItem(
                value: 'merge',
                child: AppMenuLabel(icon: Icons.merge, label: 'Merge into…'),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'delete',
                child: AppMenuLabel(icon: Icons.delete_outline, label: 'Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
