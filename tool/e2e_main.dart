/// E2E entrypoint — the REAL app main() plus the Marionette bridge.
///
/// Run with: flutter run -d linux -t tool/e2e_main.dart
/// Then drive it with the marionette CLI, passing the VM service URI
/// that flutter run prints (--uri flag).
///
/// MarionetteBinding must initialize BEFORE the app's own
/// WidgetsFlutterBinding.ensureInitialized() — the app's call then
/// simply returns the already-initialized Marionette binding, so the
/// production main() runs unmodified.
library;

import 'package:glyph/main.dart' as app;
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:marionette_material/marionette_material.dart';

Future<void> main() async {
  MarionetteBinding.ensureInitialized(
    const MarionetteConfiguration().withMaterialUi(),
  );
  await app.main();
}
