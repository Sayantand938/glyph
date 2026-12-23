import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/components/app_badge.dart';

/// Monochrome flag indicator: the shared [AppBadge] carrying the
/// flag's initial (R/Y/G). Glyph's hard rule is no color accents, so
/// flag colors are distinguished by letter and label, never by hue.
/// This wrapper owns the domain mapping (CardFlag → label); the
/// visual is the SDK-portable [AppBadge].
class FlagBadge extends StatelessWidget {
  const FlagBadge({super.key, required this.flag});

  final CardFlag flag;

  @override
  Widget build(BuildContext context) {
    if (flag == CardFlag.none) return const SizedBox.shrink();
    return AppBadge(label: flagLabel(flag).substring(0, 1));
  }
}

/// Human-readable flag name for menus and filters.
String flagLabel(CardFlag flag) => switch (flag) {
  CardFlag.none => 'None',
  CardFlag.red => 'Red',
  CardFlag.yellow => 'Yellow',
  CardFlag.green => 'Green',
};
