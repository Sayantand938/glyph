import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/app_icon.dart';

/// Header bar for the deck preview page.
/// Back button + deck name + kebab menu (rename, export, import, delete).
class DeckPreviewHeader extends StatelessWidget {
  final String deckName;
  final VoidCallback onBack;
  final VoidCallback onRename;
  final VoidCallback onExport;
  final VoidCallback onImport;
  final VoidCallback onDelete;

  const DeckPreviewHeader({
    super.key,
    required this.deckName,
    required this.onBack,
    required this.onRename,
    required this.onExport,
    required this.onImport,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colors.borderColor,
            width: colors.borderWidth,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceBg,
              border: Border.all(color: colors.borderColor, width: colors.borderWidth),
              borderRadius: BorderRadius.circular(colors.borderRadius),
            ),
            child: IconButton(
              onPressed: onBack,
              icon: AppIcon(
                AppIconName.arrowLeft,
                size: 20,
                color: colors.textPrimary,
              ),
              style: IconButton.styleFrom(
                foregroundColor: colors.textPrimary,
                hoverColor: colors.cardBgHover,
                highlightColor: colors.cardBgHover,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(colors.borderRadius),
                ),
                fixedSize: const Size(44, 44),
                minimumSize: const Size(44, 44),
                maximumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
              ),
              tooltip: 'Back',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              deckName,
              style: context.textBrand,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceBg,
              border: Border.all(color: colors.borderColor, width: colors.borderWidth),
              borderRadius: BorderRadius.circular(colors.borderRadius),
            ),
            child: PopupMenuButton<String>(
              icon: AppIcon(
                AppIconName.kebab,
                size: 20,
                color: colors.textPrimary,
              ),
              color: colors.cardBg,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(colors.borderRadius),
                side: BorderSide(
                  color: colors.borderColor,
                  width: colors.borderWidth,
                ),
              ),
              tooltip: 'Deck options',
              onSelected: (value) {
                if (value == 'rename') onRename();
                if (value == 'export') onExport();
                if (value == 'import') onImport();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (ctx) => [
                _menuItem(context, colors, 'rename', AppIconName.pencil, 'Rename deck', colors.textSecondary),
                _menuItem(context, colors, 'export', AppIconName.download, 'Export JSON', colors.textSecondary),
                _menuItem(context, colors, 'import', AppIconName.upload, 'Import JSON', colors.textSecondary),
                const PopupMenuDivider(),
                _menuItem(context, colors, 'delete', AppIconName.trash, 'Delete deck', colors.accentError),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
    BuildContext context,
    AppThemeColors colors,
    String value,
    AppIconName icon,
    String label,
    Color color,
  ) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          AppIcon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Text(
            label,
            style: context.textBody.copyWith(
              color: value == 'delete' ? colors.accentError : colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
