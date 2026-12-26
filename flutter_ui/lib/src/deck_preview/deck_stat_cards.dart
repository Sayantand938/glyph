import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Row of 5 stat cards: Total, New, Learning, Due, Mature.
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

    return Row(
      children: cards.map((c) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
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
                      fontSize: 24,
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
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
