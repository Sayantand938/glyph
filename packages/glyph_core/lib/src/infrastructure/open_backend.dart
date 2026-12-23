/// Composition roots — the only way backends get built.
///
/// The Flutter host calls [openGlyphBackend] with an absolute path from
/// `path_provider`; tests use [openGlyphBackendInMemory].
library;

import 'dart:io';

import 'package:drift/native.dart';

import '../application/facade.dart';
import 'database.dart' show GlyphDatabase;
import 'drift_glyph_backend.dart';

/// Opens (creating if needed) the SQLite database at [path] and returns
/// the wired [GlyphBackend].
GlyphBackend openGlyphBackend(String path) {
  return DriftGlyphBackend(GlyphDatabase(NativeDatabase(File(path))));
}

/// In-memory backend for tests.
GlyphBackend openGlyphBackendInMemory() {
  return DriftGlyphBackend(GlyphDatabase(NativeDatabase.memory()));
}
