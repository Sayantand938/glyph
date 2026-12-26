import 'dart:io';

import 'package:dart_engine/dart_engine.dart';

/// Singleton provider for the embedded Glyph database.
///
/// Both the Flutter app and dart_server share the same SQLite file
/// at the monorepo's `data/glyph.db`. Override with the
/// `GLYPH_DB_PATH` environment variable if needed.
///
/// For testing skeleton loaders: set GLYPH_SLOW_MS env var (e.g. 3000)
/// to add artificial delay before the database is ready.
class DatabaseProvider {
  static GlyphDatabase? _instance;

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

    final dbPath = Platform.environment['GLYPH_DB_PATH'] ?? _defaultDbPath;
    return GlyphDatabase(dbPath);
  }

  /// Default DB path: monorepo-root/data/glyph.db
  ///
  /// Resolution order (GLYPH_DB_PATH env var is checked first in _open):
  /// 1. [monorepoRoot] + /data/glyph.db
  /// 2. Hardcoded absolute path as last resort (inside monorepoRoot).
  static String get _defaultDbPath => '$monorepoRoot/data/glyph.db';

  /// Monorepo root — the directory containing dart_engine/.
  ///
  /// Walks up from the executable's directory (Platform.script), with a
  /// hardcoded absolute path as last resort. Shared by the database and
  /// the media folder (data/media/) resolution.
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
