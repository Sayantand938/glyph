import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/app_icon.dart';

/// Header bar for the add/edit note page.
/// Back button + title ("Add Note" / "Edit Note") + deck name.
class AddNoteHeader extends StatelessWidget {
  final String title;
  final String deckName;
  final VoidCallback onBack;

  const AddNoteHeader({
    super.key,
    required this.title,
    required this.deckName,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.borderColor, width: colors.borderWidth),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: AppIcon(AppIconName.arrowLeft, size: 20, color: colors.textPrimary),
            style: IconButton.styleFrom(
              foregroundColor: colors.textPrimary,
              backgroundColor: colors.surfaceBg,
              hoverColor: colors.cardBgHover,
              highlightColor: colors.cardBgHover,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(colors.borderRadius),
                side: BorderSide(color: colors.borderColor, width: colors.borderWidth),
              ),
              fixedSize: const Size(44, 44),
              minimumSize: const Size(44, 44),
              maximumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
            ),
            tooltip: 'Back',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.textBrand, overflow: TextOverflow.ellipsis),
                Text(deckName, style: context.textBody, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
