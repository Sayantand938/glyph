import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/note_image.dart';
import 'form_label.dart';

/// Image field for the add/edit note form — paste an image from the
/// clipboard. The bytes are saved to data/media/ and only the relative
/// path is kept in the note. Mirrors React AddNotePage's image section
/// (React pastes via Ctrl+V on the form; Flutter also offers a button
/// because desktop focus plumbing makes the shortcut less discoverable).
class ImageField extends StatelessWidget {
  final String? imagePath;
  final bool uploading;
  final VoidCallback onPasteImage;
  final VoidCallback onRemove;

  const ImageField({
    super.key,
    required this.imagePath,
    required this.uploading,
    required this.onPasteImage,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imagePath != null && imagePath!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FormLabel(text: 'Image', hint: '(optional, paste with Ctrl+V)'),
        if (hasImage)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: NoteImage(path: imagePath)),
              const SizedBox(width: 12),
              TextButton(
                onPressed: onRemove,
                child: const Text('REMOVE'),
              ),
            ],
          )
        else ...[
          Text(
            uploading
                ? 'Uploading...'
                : 'No image — copy an image, then press Ctrl+V or tap PASTE IMAGE.',
            style: context.textBodyDim,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: uploading ? null : onPasteImage,
              child: const Text('PASTE IMAGE'),
            ),
          ),
        ],
      ],
    );
  }
}
