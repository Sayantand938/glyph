import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:marionette_flutter/marionette_flutter.dart';

import 'src/theme.dart';
import 'src/home_page.dart';
import 'src/widgets/terminal_crt_overlay.dart';

import 'debug/marionette_config.dart' as debug_config;

void main() {
  if (kDebugMode) {
    MarionetteBinding.ensureInitialized(debug_config.buildMarionetteConfig());
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  runApp(const GlyphApp());
}

/// Hides all scrollbars — scrolling still works, just no visible thumb.
class _NoScrollbarBehavior extends ScrollBehavior {
  const _NoScrollbarBehavior();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }
}

class GlyphApp extends StatelessWidget {
  const GlyphApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Glyph',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(terminalThemeColors),
      scrollBehavior: const _NoScrollbarBehavior(),
      builder: (context, child) => Stack(
        children: [
          child!,
          const TerminalCRTOverlay(),
        ],
      ),
      home: const HomePage(),
    );
  }
}
