import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'app_icon.dart';

/// Search input with leading icon.
/// Uses M3 TextField — behavior from Material, style from theme.
/// Icon is a shared SVG — same file as React.
/// Mirrors React's SearchBar.jsx.
class AppSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String placeholder;

  const AppSearchBar({
    super.key,
    required this.controller,
    this.onChanged,
    this.placeholder = 'Search...',
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppText.body,
      decoration: InputDecoration(
        hintText: placeholder,
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 12, right: 8),
          child: AppIcon(AppIconName.search, size: 20, color: AppColors.zinc500),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 20),
      ),
    );
  }
}
