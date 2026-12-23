import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

/// Subtle dot grid across the whole background: a small round dot at
/// every [spacing] intersection, in the theme ink at low alpha.
///
/// Dots are drawn directly on the canvas in a single
/// [Canvas.drawPoints] call — no SVG asset, no per-tile picture draws,
/// no saveLayer. An earlier SVG-tiling implementation produced
/// subpixel phase drift between tiles that read as a second, coarser
/// "big grid" moiré; direct drawing keeps every dot at an exact,
/// uniform position.
class GridBackground extends StatelessWidget {
  const GridBackground({super.key, this.spacing = 12, this.dotRadius = 1.0});

  /// Distance between dots in logical pixels. 12 gives the dense
  /// small-cell grid (the app's standing look).
  final double spacing;

  /// Dot radius in logical pixels.
  final double dotRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: _DotGridPainter(
        spacing: spacing,
        dotRadius: dotRadius,
        color: scheme.onSurface.withValues(alpha: 0.2),
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({
    required this.spacing,
    required this.dotRadius,
    required this.color,
  });

  final double spacing;
  final double dotRadius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Round dots via stroke cap: one drawPoints call for the whole
    // background instead of one drawCircle per dot.
    final paint = Paint()
      ..color = color
      ..strokeWidth = dotRadius * 2
      ..strokeCap = StrokeCap.round;
    final points = <Offset>[
      for (double y = 0; y <= size.height; y += spacing)
        for (double x = 0; x <= size.width; x += spacing) Offset(x, y),
    ];
    canvas.drawPoints(PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.spacing != spacing ||
      oldDelegate.dotRadius != dotRadius ||
      oldDelegate.color != color;
}
