import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Performance panel: retention rate, total reviews, avg stability.
class PerformancePanel extends StatelessWidget {
  final DeckDetailedStats stats;

  const PerformancePanel({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final rate = stats.retentionRate;
    final rateColor = rate >= 60
        ? colors.textPrimary
        : colors.accentError;
    final barColor = rate >= 80
        ? const Color(0xFF10B981)
        : rate >= 60
            ? const Color(0xFFF59E0B)
            : const Color(0xFFEF4444);
    final labelStyle = context.textBody.copyWith(fontSize: 12);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(colors.borderRadius),
        border: Border.all(color: colors.borderColor, width: colors.borderWidth),
        boxShadow: colors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PERFORMANCE',
            style: context.textBodyFaint.copyWith(
              fontSize: 12,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w500,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Retention', style: labelStyle),
              Text(
                '${rate.toStringAsFixed(0)}%',
                style: context.textBody.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: rateColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(colors.borderRadius * 0.5),
            child: LinearProgressIndicator(
              value: (rate / 100).clamp(0.0, 1.0),
              backgroundColor: colors.surfaceBg,
              valueColor: AlwaysStoppedAnimation(barColor),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total reviews', style: labelStyle),
              Text(
                '${stats.totalReviews}',
                style: context.textBody.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Avg stability', style: labelStyle),
              Text(
                '${stats.avgStability.toStringAsFixed(1)}d',
                style: context.textBody.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
