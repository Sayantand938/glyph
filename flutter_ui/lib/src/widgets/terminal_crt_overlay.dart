import 'package:material_ui/material_ui.dart';

/// CRT monitor effect overlay for the Terminal theme.
/// Renders the screen vignette, mirroring React's
/// [data-theme="terminal"]::before pseudo-element.
/// (Scanlines were removed — React's ::after scanline overlay was
/// removed at the same time to keep the frontends in parity.)
class TerminalCRTOverlay extends StatelessWidget {
  const TerminalCRTOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      // Vignette: radial gradient darkening the edges
      // Matches React's radial-gradient(ellipse at center, transparent 50%, rgba(0,0,0,0.4) 100%)
      child: Container(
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
    );
  }
}
