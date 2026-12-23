import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';
import 'browse_bulk_menu.dart';

/// Browse screen header. In normal mode: back button + "Browse"
/// title. In select mode: × button (exits select mode), "N selected"
/// title, and the bulk actions menu.
class BrowseHeader extends StatelessWidget {
  const BrowseHeader({
    super.key,
    required this.isWide,
    required this.selectionMode,
    required this.selectedCount,
    required this.onBack,
    required this.onExitSelectMode,
    required this.onBulkAction,
  });

  final bool isWide;
  final bool selectionMode;
  final int selectedCount;

  final VoidCallback onBack;
  final VoidCallback onExitSelectMode;
  final ValueChanged<String> onBulkAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        AppIconButton(
          icon: selectionMode ? Icons.close : Icons.arrow_back,
          tooltip: selectionMode ? 'Exit select mode' : 'Back',
          bordered: false,
          onTap: selectionMode ? onExitSelectMode : onBack,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            selectionMode ? '$selectedCount selected' : 'Browse',
            overflow: TextOverflow.ellipsis,
            style: (isWide
                    ? textTheme.headlineLarge
                    : textTheme.headlineMedium)
                ?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
        ),
        if (selectionMode && selectedCount > 0)
          BrowseBulkMenu(
            selectedCount: selectedCount,
            onSelected: onBulkAction,
          ),
      ],
    );
  }
}
