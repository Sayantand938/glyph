import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_clipboard/super_clipboard.dart';

import '../../../shared/media/media_scope.dart';

/// Keyboard shortcuts and clipboard image paste for the note editor.
///
/// Ctrl/Cmd+Enter submits; Ctrl/Cmd+V pastes a clipboard image into
/// the focused field as a `![](media/<ref>)` reference. Other key
/// events are never consumed — text paste proceeds through the normal
/// shortcut path untouched.
///
/// The handler is stateless — the form passes in the callbacks and
/// the active-field tracker, keeping all field state in one place.
class NoteEditorShortcuts {
  const NoteEditorShortcuts({
    required this.onSubmit,
    required this.getActiveController,
    required this.getContext,
  });

  /// Called when Ctrl/Cmd+Enter is pressed.
  final VoidCallback onSubmit;

  /// Returns the controller of the currently focused field (the paste
  /// target), or null if no field is focused.
  final TextEditingController? Function() getActiveController;

  /// Returns the BuildContext for MediaScope lookup.
  final BuildContext Function() getContext;

  /// Clipboard image formats accepted on paste, in priority order,
  /// paired with the file extension used in the media store.
  static const _imageFormats = [
    (Formats.png, 'png'),
    (Formats.jpeg, 'jpg'),
    (Formats.webp, 'webp'),
    (Formats.gif, 'gif'),
  ];

  KeyEventResult handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final modifier = HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    if (!modifier) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      onSubmit();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyV) {
      unawaited(pasteImageFromClipboard());
    }
    return KeyEventResult.ignored;
  }

  Future<void> pasteImageFromClipboard() async {
    final context = getContext();
    final store = MediaScope.maybeOf(context);
    final clipboard = SystemClipboard.instance;
    if (store == null || clipboard == null) return;

    final reader = await clipboard.read();

    for (final (format, ext) in _imageFormats) {
      if (!reader.canProvide(format)) continue;
      reader.getFile(format, (file) async {
        final bytes = await file.readAll();
        final ref = await store.saveImage(bytes, ext);
        final controller = getActiveController();
        if (controller != null) {
          insertAtCursor(controller, '![]($ref)');
        }
      });
      return;
    }
  }

  /// Inserts [text] at the cursor (replacing any selection) in
  /// [controller], keeping the cursor after the inserted text.
  static void insertAtCursor(TextEditingController controller, String text) {
    final selection = controller.selection;
    final start = selection.isValid ? selection.start : controller.text.length;
    final end = selection.isValid ? selection.end : controller.text.length;
    final newText = controller.text.replaceRange(start, end, text);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + text.length),
    );
  }
}
