import 'package:dart_engine/dart_engine.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Singleton provider for the embedded Glyph database.
///
/// On Flutter, the database file lives in the app's documents directory.
/// The schema and queries come from [dart_engine] — this class only
/// handles platform-specific file location.
class DatabaseProvider {
  static GlyphDatabase? _instance;

  static Future<GlyphDatabase> get instance async {
    if (_instance != null) return _instance!;
    _instance = await _open();
    return _instance!;
  }

  static Future<GlyphDatabase> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, 'glyph.db');
    return GlyphDatabase(dbPath);
  }

  /// For tests — in-memory database.
  static GlyphDatabase get inMemory => GlyphDatabase.memory();

  static Future<void> close() async {
    await _instance?.close();
    _instance = null;
  }
}
