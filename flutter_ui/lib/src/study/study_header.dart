import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/app_icon.dart';

/// Header bar for the study page.
/// Back button + deck name + inline stats (total · new · due).
/// On narrow screens, stats wrap to a second row below the title.
/// The NEW/DUE filter badge lives in the tags row above the question
/// (StudyCardView), not here.
class StudyHeader extends StatelessWidget {
  final String deckName;
  final DeckStudyStats? stats;
  final VoidCallback onBack;

  const StudyHeader({
    super.key,
    required this.deckName,
    required this.stats,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.borderColor, width: colors.borderWidth),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 500;

          final backButton = Container(
            decoration: BoxDecoration(
              color: colors.surfaceBg,
              border: Border.all(color: colors.borderColor, width: colors.borderWidth),
              borderRadius: BorderRadius.circular(colors.borderRadius),
            ),
            child: IconButton(
              onPressed: onBack,
              icon: AppIcon(AppIconName.arrowLeft, size: 20, color: colors.textPrimary),
              style: IconButton.styleFrom(
                foregroundColor: colors.textPrimary,
                hoverColor: colors.hoverFill,
                highlightColor: colors.pressedFill,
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
          );

          final title = Text(
            deckName,
            style: context.textBrand,
            overflow: TextOverflow.ellipsis,
          );

          final statsRow = stats != null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StatItem(
                      value: '${stats!.total}',
                      label: 'total',
                      valueColor: colors.textPrimary,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text('·', style: TextStyle(color: colors.textMuted)),
                    ),
                    _StatItem(
                      value: '${stats!.newCount}',
                      label: 'new',
                      valueColor: colors.textPrimary,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text('·', style: TextStyle(color: colors.textMuted)),
                    ),
                    _StatItem(
                      value: '${stats!.dueCount}',
                      label: 'due',
                      valueColor: colors.textPrimary,
                    ),
                  ],
                )
              : null;

          if (isNarrow && statsRow != null) {
            // Narrow: title row, then stats on a second row
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    backButton,
                    const SizedBox(width: 12),
                    Expanded(child: title),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 56), // align with title
                  child: statsRow,
                ),
              ],
            );
          }

          // Wide: single row with stats on the right
          return Row(
            children: [
              backButton,
              const SizedBox(width: 12),
              Expanded(child: title),
              if (statsRow != null) statsRow,
            ],
          );
        },
      ),
    );
  }
}

/// Inline stat item in the header (e.g., "30 total").
class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  final Color valueColor;

  const _StatItem({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    return RichText(
      text: TextSpan(
        style: context.textBodyDim.copyWith(fontSize: 12),
        children: [
          TextSpan(
            text: value,
            style: TextStyle(
              color: valueColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          TextSpan(text: ' $label', style: TextStyle(color: colors.textPrimary)),
        ],
      ),
    );
  }
}
