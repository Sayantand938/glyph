import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';

/// Search field for the browse screen: DSL query input with a clear
/// button, debounced change handling, and immediate search on submit.
class BrowseSearchBar extends StatelessWidget {
  const BrowseSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;

  /// Called on every keystroke — the screen debounces this.
  final VoidCallback onChanged;

  /// Called when Enter / the keyboard search key is pressed.
  final VoidCallback onSubmitted;

  /// Called when the clear button is tapped.
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppInput(
      controller: controller,
      hint: 'tag:spanish is:due OR deck:French -flag:red',
      prefixIcon: Icon(
        Icons.search,
        size: 18,
        color: scheme.onSurface.withValues(alpha: 0.55),
      ),
      textInputAction: TextInputAction.search,
      onChanged: (_) => onChanged(),
      onSubmitted: (_) => onSubmitted(),
      suffixIcon: controller.text.isNotEmpty
          ? AppClearButton(
              onTap: onClear,
              tooltip: 'Clear search',
              size: 24,
              iconSize: 14,
            )
          : null,
    );
  }
}
