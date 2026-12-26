import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:shelf/shelf.dart';

import 'context.dart';

// ---- Media handlers — image files live in data/media/, DB stores paths ----

const int _maxBytes = 10 * 1024 * 1024; // 10 MB
const Set<String> _allowedExts = {'png', 'jpg', 'jpeg', 'gif', 'webp'};

const Map<String, String> _contentTypes = {
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'gif': 'image/gif',
  'webp': 'image/webp',
};

/// Short unique file stem: time-ordered + random suffix.
String _fileStem() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final rand = Random().nextInt(1 << 32).toRadixString(36).padLeft(7, '0');
  return '$time$rand';
}

/// POST /api/media?ext=png — request body is the raw image bytes.
/// Saves to `data/media/<stem>.<ext>` and returns `{'path': 'media/<stem>.<ext>'}`.
/// The returned relative path is what gets stored in the note row.
Future<Response> uploadMediaHandler(Request req) async {
  final ext = (req.url.queryParameters['ext'] ?? 'png')
      .toLowerCase()
      .replaceAll('.', '');
  if (!_allowedExts.contains(ext)) {
    return errorResponse('Unsupported image extension: $ext');
  }

  final builder = await req.read().fold<BytesBuilder>(
        BytesBuilder(copy: false),
        (b, chunk) => b..add(chunk),
      );
  final bytes = builder.takeBytes();
  if (bytes.isEmpty) return errorResponse('Empty body.');
  if (bytes.length > _maxBytes) {
    return errorResponse('Image too large (max 10 MB).', status: 413);
  }

  final name = '${_fileStem()}.$ext';
  await File('${mediaDir.path}/$name').writeAsBytes(bytes, flush: true);
  return jsonResponse({'path': 'media/$name'}, status: 201);
}

/// GET /media/`<fileName>` — serves an image file from data/media/.
/// Used by the React web UI (Flutter reads files directly from disk).
Future<Response> getMediaHandler(Request req, String fileName) async {
  // Path traversal guard — fileName must be a plain file name.
  if (fileName.contains('..') ||
      fileName.contains('/') ||
      fileName.contains('\\')) {
    return errorResponse('Invalid file name.');
  }
  final file = File('${mediaDir.path}/$fileName');
  if (!await file.exists()) return errorResponse('Not found.', status: 404);

  final ext = fileName.split('.').last.toLowerCase();
  return Response.ok(
    await file.readAsBytes(),
    headers: {'Content-Type': _contentTypes[ext] ?? 'application/octet-stream'},
  );
}
