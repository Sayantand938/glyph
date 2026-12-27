import 'dart:io';

import 'package:dart_engine/dart_engine.dart';
import 'package:path_provider/path_provider.dart';

/// Singleton provider for the embedded Glyph database.
///
/// On desktop (Linux/macOS/Windows), the database lives at the monorepo's
/// `data/glyph.db` so dart_server and Flutter share the same file.
/// On mobile (Android/iOS), it lives in the app's documents directory
/// since there is no monorepo and the install location is read-only.
///
/// Override with the `GLYPH_DB_PATH` environment variable if needed.
///
/// For testing skeleton loaders: set GLYPH_SLOW_MS env var (e.g. 3000)
/// to add artificial delay before the database is ready.
class DatabaseProvider {
  static GlyphDatabase? _instance;
  static String? _dataDir;

  static Future<GlyphDatabase> get instance async {
    if (_instance != null) return _instance!;
    _instance = await _open();
    return _instance!;
  }

  static Future<GlyphDatabase> _open() async {
    // Artificial delay for testing skeleton loaders
    final slowMs = int.tryParse(Platform.environment['GLYPH_SLOW_MS'] ?? '0') ?? 0;
    if (slowMs > 0) {
      await Future.delayed(Duration(milliseconds: slowMs));
    }

    final dbPath = Platform.environment['GLYPH_DB_PATH'] ?? await _defaultDbPath();
    return GlyphDatabase(dbPath);
  }

  /// Default DB path — platform-specific.
  static Future<String> _defaultDbPath() async {
    final dir = await dataDir();
    return '$dir/glyph.db';
  }

  /// The directory where app data (database, media) lives.
  ///
  /// - Mobile (Android/iOS): app's documents directory (writable, persistent)
  /// - Desktop: monorepo `data/` directory (shared with dart_server)
  static Future<String> dataDir() async {
    if (_dataDir != null) return _dataDir!;

    if (Platform.isAndroid || Platform.isIOS) {
      final docs = await getApplicationDocumentsDirectory();
      _dataDir = '${docs.path}/glyph';
    } else {
      _dataDir = '$monorepoRoot/data';
    }
    return _dataDir!;
  }

  /// Monorepo root — the directory containing dart_engine/.
  /// Desktop only; walks up from the executable's directory.
  static String get monorepoRoot {
    try {
      var dir = File.fromUri(Platform.script).parent;
      for (var i = 0; i < 8; i++) {
        if (Directory('${dir.path}/dart_engine').existsSync()) {
          return dir.path;
        }
        final parent = dir.parent;
        if (parent.path == dir.path) break; // filesystem root reached
        dir = parent;
      }
    } catch (_) {
      // fall through to the hardcoded path below
    }
    return '/home/sayantan/Projects/26-dec-2026/Glyph';
  }

  /// For tests — in-memory database.
  static GlyphDatabase get inMemory => GlyphDatabase.memory();

  static Future<void> close() async {
    await _instance?.close();
    _instance = null;
  }
}
