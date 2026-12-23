import 'package:material_ui/material_ui.dart';

import 'app_button.dart';

/// Standard confirmation dialog: title, message, Cancel + confirm
/// buttons. Returns `true` when confirmed, `false` when cancelled or
/// dismissed.
///
/// Use via [showDialog]:
/// ```dart
/// final confirmed = await showDialog<bool>(
///   context: context,
///   builder: (context) => AppConfirmDialog(
///     title: 'Delete note?',
///     message: 'This cannot be undone.',
///     confirmLabel: 'Delete',
///   ),
/// );
/// ```
class AppConfirmDialog extends StatelessWidget {
  const AppConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel = 'Confirm',
    this.cancelLabel = 'Cancel',
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        AppButton(
          label: cancelLabel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AppButton(
          label: confirmLabel,
          primary: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
