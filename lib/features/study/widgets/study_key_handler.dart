import 'package:flutter/services.dart'
    show KeyDownEvent, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

/// Keyboard handling for the study screen.
///
/// Keys 1–4 (top row or numpad) answer the current card while it is
/// unanswered; Enter advances once feedback is showing. Everything
/// else is left to the framework untouched.
///
/// The handler is stateless — the screen passes in the current state
/// and the callbacks, keeping all session state in one place.
class StudyKeyHandler {
  const StudyKeyHandler({
    required this.optionCount,
    required this.inSession,
    required this.hasSelection,
    required this.grading,
    required this.onAnswer,
    required this.onNext,
  });

  /// How many options the backend says exist — bounds the number keys.
  final int optionCount;
  final bool inSession;
  final bool hasSelection;
  final bool grading;

  /// Called with the 0-based option index when a digit key is pressed.
  final ValueChanged<int> onAnswer;
  final VoidCallback onNext;

  KeyEventResult handle(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final digit = digitOf(key);
    if (digit != null) {
      if (digit <= optionCount && inSession && !hasSelection && !grading) {
        onAnswer(digit - 1);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (inSession && hasSelection && !grading) onNext();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Maps a digit key (top row or numpad) to 1–4, else null.
  static int? digitOf(LogicalKeyboardKey key) => switch (key) {
        LogicalKeyboardKey.digit1 || LogicalKeyboardKey.numpad1 => 1,
        LogicalKeyboardKey.digit2 || LogicalKeyboardKey.numpad2 => 2,
        LogicalKeyboardKey.digit3 || LogicalKeyboardKey.numpad3 => 3,
        LogicalKeyboardKey.digit4 || LogicalKeyboardKey.numpad4 => 4,
        _ => null,
      };
}
