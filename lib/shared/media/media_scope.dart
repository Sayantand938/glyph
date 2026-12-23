import 'package:material_ui/material_ui.dart';

import 'media_store.dart';

/// Makes the [MediaStore] available to rich-content rendering anywhere
/// in the tree without constructor plumbing through every screen.
/// Rendering degrades gracefully (image placeholder) when no scope is
/// present, which keeps widget tests simple.
class MediaScope extends InheritedWidget {
  const MediaScope({super.key, required this.store, required super.child});

  final MediaStore store;

  static MediaStore? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MediaScope>()?.store;
  }

  @override
  bool updateShouldNotify(MediaScope oldWidget) => store != oldWidget.store;
}
