import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Form section label — uppercase header text with an optional dimmed hint.
/// Extracted from AddNotePage._buildLabel so the image field can reuse it.
/// React: block text-xs font-medium uppercase tracking-wider + dimmed hint.
class FormLabel extends StatelessWidget {
  final String text;
  final String? hint;

  const FormLabel({super.key, required this.text, this.hint});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text.toUpperCase(),
          style: context.textTableHeader,
          children: hint != null
              ? [
                  TextSpan(
                    text: '  $hint',
                    style: context.textTableHeader.copyWith(
                      color: colors.textMuted, // React: text-term-dim #00CC33
                      letterSpacing: 0.0,
                    ),
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}
