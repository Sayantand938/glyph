import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Grid of 5 stat cards: Total, New, Learning, Due, Mature.
/// Wide screens: single row of 5. Narrow screens: 3+2 wrapped grid.
class DeckStatCards extends StatelessWidget {
  final DeckDetailedStats stats;

  const DeckStatCards({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final cards = [
      ('Total', stats.total, colors.textPrimary),
      ('New', stats.newCount, colors.textPrimary),
      ('Learning', stats.learningCount, colors.textPrimary),
      ('Due', stats.dueCount, colors.textPrimary),
      ('Mature', stats.reviewCount, colors.textPrimary),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 500;

        if (isNarrow) {
          // 3 + 2 grid on narrow screens
          return Column(
            children: [
              Row(
                children: cards.take(3).map((c) => _buildCard(context, c, colors)).toList(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ...cards.skip(3).map((c) => _buildCard(context, c, colors)),
                  // Spacer to align 2 cards with the 3-col grid above
                  Expanded(child: const SizedBox.shrink()),
                ],
              ),
            ],
          );
        }

        // Single row of 5 on wide screens
        return Row(
          children: cards.map((c) => _buildCard(context, c, colors)).toList(),
        );
      },
    );
  }

  Widget _buildCard(BuildContext context, (String, int, Color) c, AppThemeColors colors) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: colors.cardBg,
            borderRadius: BorderRadius.circular(colors.borderRadius),
            border: Border.all(color: colors.borderColor, width: colors.borderWidth),
            boxShadow: colors.cardShadow,
          ),
          child: Column(
            children: [
              Text(
                '${c.$2}',
                style: context.textBody.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: c.$3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                c.$1.toUpperCase(),
                style: context.textBodyFaint.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                  color: colors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
