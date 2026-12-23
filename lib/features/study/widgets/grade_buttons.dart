import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/components/app_button.dart';

/// The two grading buttons — Pass and Fail, nothing else.
///
/// Pass is filled (primary), Fail is outlined; both are 56px tall
/// with the neo-brutalist hard offset shadow. Disabled while a
/// grade is in flight.
class GradeButtons extends StatelessWidget {
  const GradeButtons({super.key, required this.onGrade, required this.enabled});

  final void Function(ReviewGrade grade) onGrade;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppButton(
            label: 'Fail',
            onPressed: enabled ? () => onGrade(ReviewGrade.fail) : null,
            height: 56,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: AppButton(
            label: 'Pass',
            onPressed: enabled ? () => onGrade(ReviewGrade.pass) : null,
            primary: true,
            height: 56,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
