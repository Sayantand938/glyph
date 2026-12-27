import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../media_helper.dart';

/// Note image — renders the image stored at note.imagePath.
/// The path is relative (`media/<file>`) into the app's data directory;
/// the file is read directly from disk. Mirrors React's NoteImage.jsx
/// (which loads the same file over HTTP from the dart_server).
class NoteImage extends StatelessWidget {
  final String? path;

  const NoteImage({super.key, required this.path});

  @override
  Widget build(BuildContext context) {
    final p = path;
    if (p == null || p.isEmpty) return const SizedBox.shrink();

    return FutureBuilder<String>(
      future: MediaHelper.resolveMediaPath(p),
      builder: (context, snapshot) {
        final resolved = snapshot.data;
        if (resolved == null) return const SizedBox.shrink();
        final file = File(resolved);
        if (!file.existsSync()) return const SizedBox.shrink();

        final colors = context.themeColors;
        return Container(
          margin: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(
            border: Border.all(color: colors.borderColor, width: colors.borderWidth),
            borderRadius: BorderRadius.circular(colors.borderRadius),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 256), // React: max-h-64
            child: Image.file(file, fit: BoxFit.contain),
          ),
        );
      },
    );
  }
}
