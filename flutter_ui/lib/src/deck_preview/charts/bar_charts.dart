import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Bar chart: reviews per day for the last 14 days (7 on narrow screens).
class ReviewsBarChart extends StatelessWidget {
  final Map<String, int> data;
  final bool isNarrow;

  const ReviewsBarChart({super.key, required this.data, this.isNarrow = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final entries = data.entries.toList();
    final dayCount = isNarrow ? 7 : 14;
    final shown = entries.length > dayCount
        ? entries.sublist(entries.length - dayCount)
        : entries;
    final max = shown.map((e) => e.value).fold(0, (a, b) => a > b ? a : b);
    final maxVal = max > 0 ? max : 1;
    final labelSize = isNarrow ? 10.0 : 9.0;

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
            isNarrow ? 'REVIEWS · LAST 7 DAYS' : 'REVIEWS · LAST 14 DAYS',
            style: context.textBodyFaint.copyWith(
              fontSize: 12,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w500,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: shown.map((e) {
                final day = e.key.substring(8);
                final height = maxVal > 0 ? (e.value / maxVal) * 72.0 : 2.0;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: height.clamp(2.0, 72.0),
                          decoration: BoxDecoration(
                            color: const Color(0xB33B82F6),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          day,
                          style: context.textBodyFaint.copyWith(
                            fontSize: labelSize,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bar chart: due card forecast for the next 7 days.
class DueForecastChart extends StatelessWidget {
  final Map<String, int> data;

  const DueForecastChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final entries = data.entries.toList();
    final max = entries.map((e) => e.value).fold(0, (a, b) => a > b ? a : b);
    final maxVal = max > 0 ? max : 1;
    const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 500;
        final labelSize = isNarrow ? 10.0 : 9.0;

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
                'DUE FORECAST · NEXT 7 DAYS',
                style: context.textBodyFaint.copyWith(
                  fontSize: 12,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w500,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 96,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: entries.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final e = entry.value;
                    final d = DateTime.parse('${e.key}T00:00:00');
                    final dayLabel = dayNames[d.weekday % 7];
                    final height = maxVal > 0 ? (e.value / maxVal) * 56.0 : 2.0;
                    final isToday = idx == 0;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (e.value > 0)
                              Text(
                                '${e.value}',
                                style: context.textBodyFaint.copyWith(
                                  fontSize: isNarrow ? 11 : 10,
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            const SizedBox(height: 2),
                            Container(
                              height: height.clamp(2.0, 56.0),
                              decoration: BoxDecoration(
                                color: isToday
                                    ? const Color(0xCC10B981)
                                    : const Color(0x6610B981),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(2),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              dayLabel,
                              style: context.textBodyFaint.copyWith(
                                fontSize: labelSize,
                                color: isToday ? colors.textPrimary : colors.textMuted,
                                fontWeight: isToday ? FontWeight.w500 : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
