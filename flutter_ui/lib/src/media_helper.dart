import 'dart:io';
import 'dart:math';

import 'database_provider.dart';

/// Media folder helpers — note images live in `<dataDir>/media/`
/// and the notes table stores only the relative path (`media/<file>`).
///
/// On desktop, dataDir is the monorepo's `data/` (shared with dart_server).
/// On mobile, it's the app's documents directory.
///
/// The dart_server resolves the same folder as a sibling of the database
/// file, so both clients agree on paths. React uploads bytes over HTTP;
/// Flutter writes files directly.
class MediaHelper {
  /// The media/ directory (created on demand when saving).
  static Future<Directory> get mediaDir async =>
      Directory('${await DatabaseProvider.dataDir()}/media');

  /// Resolves a stored relative path (`media/<file>`) to an absolute path.
  static Future<String> resolveMediaPath(String relativePath) async =>
      '${await DatabaseProvider.dataDir()}/$relativePath';

  /// Short unique file stem: time-ordered + random suffix (same scheme
  /// as the dart_server's upload handler).
  static String _fileStem() {
    final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final rand = Random().nextInt(1 << 32).toRadixString(36).padLeft(7, '0');
    return '$time$rand';
  }

  /// Reads an image from the system clipboard and saves it to media/.
  /// Returns the relative path (`media/<file>`), or null when the
  /// clipboard holds no image.
  ///
  /// Flutter's Clipboard API does not support images on Linux desktop,
  /// so this shells out to wl-paste (Wayland) with an xclip (X11) fallback.
  static Future<String?> saveClipboardImage() async {
    List<int>? bytes;
    String ext = 'png';

    // Wayland: wl-paste — detect the image mime type, then read raw bytes.
    try {
      final types = await Process.run('wl-paste', ['--list-types']);
      if (types.exitCode == 0) {
        final list = (types.stdout as String).split('\n');
        final imageType = list.firstWhere(
          (t) => t.startsWith('image/'),
          orElse: () => '',
        );
        if (imageType.isNotEmpty) {
          ext = imageType.split('/').last.replaceAll('jpeg', 'jpg');
          final result = await Process.run(
            'wl-paste',
            ['--no-newline', '--type', imageType],
            stdoutEncoding: null, // raw bytes, not decoded text
          );
          if (result.exitCode == 0) bytes = result.stdout as List<int>;
        }
      }
    } catch (_) {
      // wl-paste unavailable — fall through to xclip
    }

    // X11 fallback: xclip
    if (bytes == null) {
      try {
        final result = await Process.run(
          'xclip',
          ['-selection', 'clipboard', '-t', 'image/png', '-o'],
          stdoutEncoding: null,
        );
        if (result.exitCode == 0) bytes = result.stdout as List<int>;
      } catch (_) {
        // no clipboard tool available
      }
    }

    if (bytes == null || bytes.isEmpty) return null;

    final dir = await mediaDir;
    await dir.create(recursive: true);
    final name = '${_fileStem()}.$ext';
    await File('${dir.path}/$name').writeAsBytes(bytes, flush: true);
    return 'media/$name';
  }
}
