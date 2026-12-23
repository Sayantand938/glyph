import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// A themed dropdown button in the app's visual language: canvas
/// fill, [AppTokens.radiusMd] radius, 1px outline border, 48dp height.
///
/// Wraps [DropdownButton] with the kit's framing so feature screens
/// never build dropdown chrome themselves. The dropdown menu popup
/// inherits the root theme's [NoSplash.splashFactory].
///
/// Usage:
///   AppDropdown(
///     value: _tagFilter,
///     items: [
///       const DropdownMenuItem(value: null, child: Text('All tags')),
///       for (final tag in tags)
///         DropdownMenuItem(value: tag.name, child: Text(tag.name)),
///     ],
///     onChanged: (v) => setState(() => _tagFilter = v),
///   )
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.isExpanded = true,
  });

  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final Widget? hint;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.centerLeft,
      child: DropdownButton<T>(
        value: value,
        items: items,
        onChanged: onChanged,
        hint: hint,
        isExpanded: isExpanded,
        underline: const SizedBox.shrink(),
        icon: const Icon(Icons.arrow_drop_down),
        style: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
        dropdownColor: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      ),
    );
  }
}
