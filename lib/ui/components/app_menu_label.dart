import 'package:material_ui/material_ui.dart';

/// The standard action row inside a popup menu: a leading icon and a
/// label, on the same geometry as the flag rows in the browse menus
/// (20px lead — matching the FlagBadge's 20×20 badge — and an 8px gap).
///
/// Lives in the kit because the icon+label menu row repeats across
/// the browse and tag menus; menus compose this instead of
/// hand-rolling Rows, so every action menu stays visually consistent.
class AppMenuLabel extends StatelessWidget {
  const AppMenuLabel({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 8),
        Text(label),
      ],
    );
  }
}
