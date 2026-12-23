import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

/// Flag indicator: a small filled color block in the flag's hue
/// (red / yellow / green). This is the standing, user-approved
/// exception to Glyph's monochrome rule — the user explicitly asked
/// for color blocks instead of letter badges. The block carries no
/// text; menus and filters use [flagLabel] for the name.
class FlagBadge extends StatelessWidget {
  const FlagBadge({super.key, required this.flag});

  final CardFlag flag;

  @override
  Widget build(BuildContext context) {
    if (flag == CardFlag.none) return const SizedBox.shrink();
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: flagColor(flag),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

/// The display hue for a flag. Only used by [FlagBadge] — the one
/// place color is allowed (user-approved monochrome exception).
Color flagColor(CardFlag flag) => switch (flag) {
  CardFlag.none => const Color(0x00000000),
  CardFlag.red => const Color(0xFFE53935),
  CardFlag.yellow => const Color(0xFFFDD835),
  CardFlag.green => const Color(0xFF43A047),
};

/// Human-readable flag name for menus and filters.
String flagLabel(CardFlag flag) => switch (flag) {
  CardFlag.none => 'None',
  CardFlag.red => 'Red',
  CardFlag.yellow => 'Yellow',
  CardFlag.green => 'Green',
};
