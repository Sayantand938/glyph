import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/rich_content.dart';
import '../../../ui/tokens.dart';

/// The study prompt: question, the four options, and the reveal.
///
/// Before [revealed] the options are plain and a "Show answer" button
/// sits below them. After revealing, the correct option inverts
/// (filled) with a check, and the explanation appears when present.
/// Grading itself is the user's call — [GradeButtons] handles that.
class StudyPrompt extends StatelessWidget {
  const StudyPrompt({
    super.key,
    required this.studyCard,
    required this.revealed,
    required this.onReveal,
  });

  final StudyCard studyCard;
  final bool revealed;
  final VoidCallback onReveal;

  static String optionAt(Note note, int index) => switch (index) {
    0 => note.option1,
    1 => note.option2,
    2 => note.option3,
    _ => note.option4,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final note = studyCard.note;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RichContent(
          text: note.question,
          textStyle: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 24),
        for (var i = 0; i < 4; i++) ...[
          _option(scheme, textTheme, i, note),
          const SizedBox(height: 12),
        ],
        if (!revealed) ...[
          const SizedBox(height: 12),
          _revealButton(scheme),
        ] else if (note.explanation.isNotEmpty) ...[
          const SizedBox(height: 12),
          _explanation(scheme, textTheme, note.explanation),
        ],
      ],
    );
  }

  Widget _option(
    ColorScheme scheme,
    TextTheme textTheme,
    int index,
    Note note,
  ) {
    final isCorrect = revealed && note.answer == index + 1;
    final background = isCorrect ? scheme.primary : scheme.surface;
    final foreground = isCorrect ? scheme.onPrimary : scheme.onSurface;
    final radius = BorderRadius.circular(4);

    return Container(
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: scheme.outline),
        borderRadius: radius,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // Number badge — inverts with the option when correct.
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isCorrect ? scheme.onPrimary : scheme.primary,
              borderRadius: BorderRadius.circular(4),
            ),
            alignment: Alignment.center,
            child: Text(
              '${index + 1}',
              style: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: isCorrect ? scheme.primary : scheme.onPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: RichContent(
              text: optionAt(note, index),
              textStyle: textTheme.bodyLarge?.copyWith(
                fontWeight: isCorrect ? FontWeight.w800 : FontWeight.w500,
                color: foreground,
              ),
            ),
          ),
          if (isCorrect) ...[
            const SizedBox(width: 8),
            Icon(Icons.check, color: foreground, size: 20),
          ],
        ],
      ),
    );
  }

  Widget _revealButton(ColorScheme scheme) {
    final radius = BorderRadius.circular(4);
    return Container(
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: radius,
        // Ink-filled button: gray-tone shadow so it doesn't merge
        // into the fill.
        boxShadow: hardShadowGray(scheme),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: FilledButton(
          onPressed: onReveal,
          style: FilledButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            shape: RoundedRectangleBorder(borderRadius: radius),
          ),
          child: const Text(
            'Show answer',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  Widget _explanation(
    ColorScheme scheme,
    TextTheme textTheme,
    String explanation,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(4),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'EXPLANATION',
            style: textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          RichContent(
            text: explanation,
            textStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}
