import 'package:material_ui/material_ui.dart';

import 'src/theme.dart';
import 'src/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GlyphApp());
}

class GlyphApp extends StatelessWidget {
  const GlyphApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Glyph',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomePage(),
    );
  }
}
