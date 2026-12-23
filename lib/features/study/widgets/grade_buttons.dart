import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/tokens.dart';

/// The two grading buttons — Pass and Fail, nothing else.
///
/// Pass is filled (primary), Fail is outlined; both are 56px tall,
/// square-ish (4px radius) with the neo-brutalist hard offset shadow.
/// Disabled while a grade is in flight.
class GradeButtons extends StatelessWidget {
  const GradeButtons({super.key, required this.onGrade, required this.enabled});

  final void Function(ReviewGrade grade) onGrade;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: _button(
            scheme,
            label: 'Fail',
            filled: false,
            onPressed: enabled ? () => onGrade(ReviewGrade.fail) : null,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _button(
            scheme,
            label: 'Pass',
            filled: true,
            onPressed: enabled ? () => onGrade(ReviewGrade.pass) : null,
          ),
        ),
      ],
    );
  }

  Widget _button(
    ColorScheme scheme, {
    required String label,
    required bool filled,
    required VoidCallback? onPressed,
  }) {
    final radius = BorderRadius.circular(4);
    final background = filled ? scheme.primary : scheme.surface;
    final foreground = filled ? scheme.onPrimary : scheme.onSurface;

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: radius,
        // The filled (ink) button casts the gray-tone shadow so it
        // doesn't merge into the fill; the outlined one casts ink.
        boxShadow: filled ? hardShadowGray(scheme) : hardShadow(scheme),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: filled
            ? FilledButton(
                onPressed: onPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: background,
                  foregroundColor: foreground,
                  shape: RoundedRectangleBorder(borderRadius: radius),
                ),
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              )
            : OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  backgroundColor: background,
                  foregroundColor: foreground,
                  side: BorderSide(color: scheme.outline),
                  shape: RoundedRectangleBorder(borderRadius: radius),
                ),
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
      ),
    );
  }
}
