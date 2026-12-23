import 'dart:io';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

/// Filesystem store for note media (Anki-style): images live in
/// `<app_support>/media/<uuid>.<ext>` and note fields reference them as
/// `![](media/<uuid>.<ext>)`. Only the relative reference is stored in
/// the database — never image bytes.
class MediaStore {
  MediaStore(Directory appSupportDir)
    : dir = Directory('${appSupportDir.path}/media');

  /// The media directory itself (`<app_support>/media`).
  final Directory dir;

  static const _uuid = Uuid();

  /// Valid references look like `media/<name>.<ext>` with a conservative
  /// name alphabet — no absolute paths, no `..` traversal, no spaces.
  static final RegExp refPattern = RegExp(
    r'^media/[A-Za-z0-9_-]+\.[A-Za-z0-9]+$',
  );

  Future<void> ensureExists() => dir.create(recursive: true);

  bool isValidRef(String ref) => refPattern.hasMatch(ref);

  /// Absolute filesystem path for a validated reference.
  ///
  /// Throws [ArgumentError] for invalid references — callers must check
  /// [isValidRef] first (rendering code does).
  String resolvePath(String ref) {
    if (!isValidRef(ref)) {
      throw ArgumentError('Invalid media reference: $ref');
    }
    return '${dir.path}/${ref.substring('media/'.length)}';
  }

  /// Saves image bytes under a fresh uuid name and returns the
  /// note-field reference (`media/<uuid>.<ext>`).
  Future<String> saveImage(Uint8List bytes, String extension) async {
    await ensureExists();
    final ext = extension.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (ext.isEmpty) throw ArgumentError('Invalid image extension');
    final name = '${_uuid.v4()}.$ext';
    await File('${dir.path}/$name').writeAsBytes(bytes, flush: true);
    return 'media/$name';
  }

  /// Deletes files in the media directory that no note references.
  /// [referencedRefs] are `media/...` references collected from all
  /// note fields. Returns the number of files deleted.
  Future<int> cleanupOrphans(Iterable<String> referencedRefs) async {
    if (!await dir.exists()) return 0;
    final keep = <String>{
      for (final ref in referencedRefs)
        if (isValidRef(ref)) ref.substring('media/'.length),
    };
    var deleted = 0;
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (!keep.contains(name)) {
        await entity.delete();
        deleted++;
      }
    }
    return deleted;
  }
}

/// Extracts every `media/...` reference from a note field's text —
/// used to collect the live reference set for orphan cleanup.
Iterable<String> extractMediaRefs(String text) sync* {
  for (final match
      in RegExp(r'media/[A-Za-z0-9_-]+\.[A-Za-z0-9]+').allMatches(text)) {
    yield match[0]!;
  }
}
