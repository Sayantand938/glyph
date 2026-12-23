import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../media/media_scope.dart';

/// Renders a `media/<file>` reference as an image from the app's media
/// directory. Missing files, invalid references and load failures show
/// a monochrome placeholder — tap it to retry the load.
class MediaImage extends StatefulWidget {
  const MediaImage({super.key, required this.ref});

  final String ref;

  @override
  State<MediaImage> createState() => _MediaImageState();
}

class _MediaImageState extends State<MediaImage> {
  int _attempt = 0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final store = MediaScope.maybeOf(context);
    if (store == null || !store.isValidRef(widget.ref)) {
      return _placeholder(context, 'Invalid media reference');
    }
    final file = File(store.resolvePath(widget.ref));
    if (!file.existsSync()) {
      return _placeholder(context, 'Image not found');
    }
    return Container(
      key: ValueKey('${widget.ref}:$_attempt'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.file(
        file,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            _placeholder(context, 'Could not load image'),
      ),
    );
  }

  Widget _placeholder(BuildContext context, String message) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () => setState(() => _attempt++),
        borderRadius: BorderRadius.circular(4),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.broken_image_outlined,
                color: scheme.onSurface.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              Text(
                'Tap to retry',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
