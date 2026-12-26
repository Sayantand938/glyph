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
  static const String _defaultDbPath =
      '/home/sayantan/Projects/26-dec-2026/Glyph/data/glyph.db';

  /// For tests — in-memory database.
  static GlyphDatabase get inMemory => GlyphDatabase.memory();

  static Future<void> close() async {
    await _instance?.close();
    _instance = null;
  }
}
