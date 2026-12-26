import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// FSRS state badge — New, Learning, or Mature.
/// All badges use the same terminal styling (transparent bg, green border, uppercase).
class NoteStateBadge extends StatelessWidget {
  final Note note;

  const NoteStateBadge({super.key, required this.note});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final String label;
    if (note.fsrsLastReview == null) {
      label = 'New';
    } else if (note.fsrsState == 1 || note.fsrsState == 3) {
      label = 'Learning';
    } else {
      label = 'Mature';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(colors.borderRadius * 0.75),
        border: Border.all(color: colors.borderColor),
      ),
      child: Text(
        label.toUpperCase(),
        style: context.textBodyFaint.copyWith(
          fontSize: 14,
          color: colors.textPrimary,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}
