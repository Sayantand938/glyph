import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/rich_content.dart';
import '../../../ui/components/app_card.dart';
import '../../../ui/tokens.dart';

/// The study prompt: question and the options.
///
/// While unanswered, each option is a tappable [AppCard] — pressing
/// one (or its number key) submits the answer through [onSelect].
/// Once [selected] is non-null the prompt shows feedback: the correct
/// option inverts (filled) with a check, a wrong pick keeps the
/// canvas but gains a heavy outline and a cross, and the explanation
/// appears when present. Options stop taking taps after answering.
///
/// [optionCount] comes from [Limits.answerOptionCount] — the backend
/// sets how many options exist; this widget never mirrors that number.
class StudyPrompt extends StatelessWidget {
  const StudyPrompt({
    super.key,
    required this.studyCard,
    required this.optionCount,
    required this.selected,
    required this.onSelect,
  });

  final StudyCard studyCard;

  /// How many options to render, from the backend's [Limits].
  final int optionCount;

  /// Index (0–3) of the option the user picked, or null while the
  /// card is still unanswered.
  final int? selected;

  /// Called with the pressed option's index (0–3). Only fires while
  /// [selected] is null.
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final note = studyCard.note;
    final answered = selected != null;
    final shown = note.options.take(optionCount).toList();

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
        for (var i = 0; i < shown.length; i++) ...[
          _option(scheme, textTheme, i, shown[i], note, answered),
          const SizedBox(height: 12),
        ],
        if (answered && note.explanation.isNotEmpty) ...[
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
    String text,
    Note note,
    bool answered,
  ) {
    final isCorrect = answered && note.answer == index + 1;
    final isWrongPick = answered && selected == index && !isCorrect;
    final background = isCorrect ? scheme.primary : scheme.surface;
    final foreground = isCorrect ? scheme.onPrimary : scheme.onSurface;

    // Flat at rest (zero shadow offset keeps the original look);
    // unanswered options lift 1px on hover as the tap affordance.
    return AppCard(
      onTap: answered ? null : () => onSelect(index),
      color: background,
      borderColor: isWrongPick ? scheme.onSurface : scheme.outline,
      borderWidth:
          isWrongPick ? AppTokens.borderHeavy : AppTokens.borderThin,
      hoverLift: answered ? null : AppTokens.hoverLift,
      baseOffset: 0,
      grayShadow: isCorrect,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Number badge — inverts with the option when correct.
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isCorrect ? scheme.onPrimary : scheme.primary,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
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
                text: text,
                // Not selectable: the selection gestures would win
                // the arena over the option card's own tap (the same
                // trap browse cards avoid). The question and the
                // explanation stay selectable.
                selectable: false,
                textStyle: textTheme.bodyLarge?.copyWith(
                  fontWeight: isCorrect ? FontWeight.w800 : FontWeight.w500,
                  color: foreground,
                ),
              ),
            ),
            if (isCorrect) ...[
              const SizedBox(width: 8),
              Icon(Icons.check, color: foreground, size: 20),
            ] else if (isWrongPick) ...[
              const SizedBox(width: 8),
              Icon(Icons.close, color: scheme.onSurface, size: 20),
            ],
          ],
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
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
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
