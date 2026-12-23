import 'package:material_ui/material_ui.dart';

import 'app_button.dart';
import 'app_input.dart';

/// A themed AlertDialog with a single text input and Cancel/Confirm
/// actions. Owns its controller — disposed with the dialog route.
/// Returns the entered text on confirm, null on cancel/dismiss.
///
/// Usage:
///   final String? result = await showDialog(
///     context: context,
///     builder: (_) => AppTextInputDialog(
///       title: 'Rename deck',
///       hint: 'Deck name',
///       initialText: currentName,
///       confirmLabel: 'Rename',
///     ),
///   );
class AppTextInputDialog extends StatefulWidget {
  const AppTextInputDialog({
    super.key,
    required this.title,
    required this.hint,
    this.initialText = '',
    this.confirmLabel = 'OK',
    this.cancelLabel = 'Cancel',
  });

  final String title;
  final String hint;
  final String initialText;
  final String confirmLabel;
  final String cancelLabel;

  @override
  State<AppTextInputDialog> createState() => _AppTextInputDialogState();
}

class _AppTextInputDialogState extends State<AppTextInputDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      backgroundColor: scheme.surfaceContainer,
      title: Text(widget.title, style: TextStyle(color: scheme.onSurface)),
      content: AppInput(
        controller: _controller,
        hint: widget.hint,
        autofocus: true,
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        AppButton(
          label: widget.cancelLabel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: widget.confirmLabel,
          primary: true,
          onPressed: () => Navigator.of(context).pop(_controller.text),
        ),
      ],
    );
  }
}
