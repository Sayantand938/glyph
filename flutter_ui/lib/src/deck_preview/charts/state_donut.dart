import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Donut chart showing card state distribution (New / Learning / Mature).
class StateDonutChart extends StatelessWidget {
  final DeckDetailedStats stats;

  const StateDonutChart({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final total = stats.total > 0 ? stats.total : 1;
    // Chart segments use static colors (not theme colors) — matches React
    // where SVG stroke colors aren't overridden by theme CSS (only text color is).
    final segments = [
      ('New', stats.newCount, const Color(0xFF3B82F6)),     // blue500
      ('Learning', stats.learningCount, const Color(0xFFFBBF24)), // amber400
      ('Mature', stats.reviewCount, const Color(0xFF10B981)),  // emerald500
    ].where((s) => s.$2 > 0).toList();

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
            'CARD STATES',
            style: context.textBodyFaint.copyWith(
              fontSize: 12,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w500,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 300;
              final donutSize = isNarrow ? 80.0 : 100.0;

              final donut = SizedBox(
                width: donutSize,
                height: donutSize,
                child: CustomPaint(
                  painter: _DonutPainter(
                    segments: segments
                        .map((s) => (s.$2 / total, s.$3))
                        .toList(),
                    total: stats.total,
                    colors: colors,
                    textStyle: context.textBody,
                  ),
                ),
              );

              final legend = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: segments.map((s) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: s.$3,
                            shape: BoxShape.rectangle,
                            borderRadius: BorderRadius.zero,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${s.$1} ',
                          style: context.textBody.copyWith(fontSize: 12),
                        ),
                        Text(
                          '${s.$2}',
                          style: context.textBody.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );

              if (isNarrow) {
                return Column(
                  children: [
                    donut,
                    const SizedBox(height: 12),
                    legend,
                  ],
                );
              }

              return Row(
                children: [
                  donut,
                  const SizedBox(width: 16),
                  Expanded(child: legend),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<(double, Color)> segments;
  final int total;
  final AppThemeColors colors;
  final TextStyle textStyle;

  _DonutPainter({
    required this.segments,
    required this.total,
    required this.colors,
    required this.textStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    const strokeWidth = 12.0;

    final bgPaint = Paint()
      ..color = const Color(0xFF27272A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    var startAngle = -3.14159265358979 / 2;
    for (final (fraction, color) in segments) {
      final sweepAngle = fraction * 2 * 3.14159265358979;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }

    final textPainter = TextPainter(
      text: TextSpan(
        text: '$total',
        style: textStyle.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: const Color(0xFFFFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
