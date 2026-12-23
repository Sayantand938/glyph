import 'package:glyph_core/glyph_core_infra.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'shared/media/media_store.dart';
import 'shared/widgets/error_boundary.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Last-resort boundary for build-time exceptions anywhere in the tree.
  ErrorWidget.builder = (details) => GlyphErrorBoundary(details: details);
  final dir = await getApplicationSupportDirectory();
  runApp(
    GlyphBootstrapApp(
      openBackend: () async => openGlyphBackend('${dir.path}/glyph.sqlite'),
      mediaStore: MediaStore(dir),
    ),
  );
}
