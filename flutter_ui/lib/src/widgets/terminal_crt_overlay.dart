import 'package:material_ui/material_ui.dart';

/// CRT monitor effect overlay for the Terminal theme.
/// Renders scanlines + screen vignette, mirroring React's
/// [data-theme="terminal"]::before and ::after pseudo-elements.
class TerminalCRTOverlay extends StatelessWidget {
  const TerminalCRTOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          // Vignette: radial gradient darkening the edges
          // Matches React's radial-gradient(ellipse at center, transparent 50%, rgba(0,0,0,0.4) 100%)
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.4,
                colors: [
                  Color(0x00000000), // transparent center
                  Color(0x00000000), // transparent until 50%
                  Color(0x66000000), // rgba(0,0,0,0.4) at edges
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
          // Scanlines: horizontal lines every 3px
          CustomPaint(
            painter: const _ScanlinesPainter(),
            child: const SizedBox.expand(),
          ),
        ],
      ),
    );
  }
}

/// Draws horizontal CRT scanlines matching React's
/// `repeating-linear-gradient(0deg, transparent, transparent 1px, rgba(0,0,0,0.1) 1px, rgba(0,0,0,0.1) 3px)`.
///
/// React anchors the gradient from the bottom edge (0deg points up).
/// From the top, the pattern is: 2px black, 1px gap, repeating every 3px.
/// We start at y=0 with a black line to match React's top-down pattern.
class _ScanlinesPainter extends CustomPainter {
  const _ScanlinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 10% black (was 25% — 0x40). Lower opacity keeps the CRT vibe
    // without dimming every third pixel row of small text, which read
    // as blurry/striped at 12-14px font sizes.
    final paint = Paint()..color = const Color(0x1A000000); // rgba(0,0,0,0.10)
    const lineHeight = 2.0;
    const period = 3.0; // 2px line + 1px gap

    // Start at y=0 with black (matches React's bottom-anchored gradient
    // when viewed top-down on heights divisible by 3).
    for (double y = 0; y < size.height; y += period) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, lineHeight),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
