import 'dart:ui' show Picture;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Subtle SVG grid tiled across the whole background.
/// The black SVG lines are recolored per theme (ink at low alpha)
/// through a srcIn color filter, so one asset serves light and dark.
class GridBackground extends StatefulWidget {
  const GridBackground({super.key});

  @override
  State<GridBackground> createState() => _GridBackgroundState();
}

class _GridBackgroundState extends State<GridBackground> {
  Picture? _picture;
  Size _tile = const Size(48, 48);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await vg.loadPicture(
        const SvgAssetLoader('assets/grid.svg'),
        null,
      );
      if (!mounted) {
        info.picture.dispose();
        return;
      }
      setState(() {
        _picture = info.picture;
        _tile = info.size;
      });
    } catch (_) {
      // Decorative only — paint nothing if the asset fails to load.
    }
  }

  @override
  void dispose() {
    _picture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: _GridPainter(
        picture: _picture,
        tile: _tile,
        color: scheme.onSurface.withValues(alpha: 0.07),
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter({
    required this.picture,
    required this.tile,
    required this.color,
  });

  final Picture? picture;
  final Size tile;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final picture = this.picture;
    if (picture == null || tile.isEmpty) return;

    // saveLayer's paint applies the color filter on restore,
    // recoloring the SVG's black lines to the theme ink.
    final paint = Paint()
      ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn);
    canvas.saveLayer(Offset.zero & size, paint);
    for (double y = 0; y < size.height; y += tile.height) {
      for (double x = 0; x < size.width; x += tile.width) {
        canvas
          ..save()
          ..translate(x, y)
          ..drawPicture(picture)
          ..restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.picture != picture || oldDelegate.color != color;
}
