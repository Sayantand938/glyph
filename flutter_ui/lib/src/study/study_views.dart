import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/markdown_text.dart';
import '../widgets/note_image.dart';
import '../widgets/tag_pill.dart';
import 'study_option_button.dart';

/// "Session Complete" view shown when no more cards are due.
class StudyCompleteView extends StatelessWidget {
  final int reviewedCount;
  final VoidCallback onBack;

  const StudyCompleteView({
    super.key,
    required this.reviewedCount,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('🎉', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 16),
        Text('Session Complete!', style: context.textBrand),
        const SizedBox(height: 8),
        Text(
          'Reviewed $reviewedCount card${reviewedCount != 1 ? 's' : ''}',
          style: context.textBodyMuted,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: onBack,
          // Outlined .btn look comes from the central filledButtonTheme.
          child: const Text('BACK TO DECK'),
        ),
      ],
    );
  }
}

/// Error view shown when the study session fails to load.
class StudyErrorView extends StatelessWidget {
  final String error;

  const StudyErrorView({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    return Center(
      child: Text(
        error,
        style: context.textBody.copyWith(color: colors.accentErrorHover),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// The main study card view: tags, question, options, explanation.
class StudyCardView extends StatelessWidget {
  final Note card;
  final String filter; // 'all' | 'new' | 'due' — shown as a pill in the tags row
  final int? selectedOption;
  final ReviewResult? reviewResult;
  final bool answered;
  final void Function(int) onOptionClick;

  const StudyCardView({
    super.key,
    required this.card,
    this.filter = 'all',
    required this.selectedOption,
    required this.reviewResult,
    required this.answered,
    required this.onOptionClick,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final options = [card.option1, card.option2, card.option3, card.option4];
    // Grade from the card itself (Note.answer is already loaded) so feedback
    // is instant — reviewResult only arrives after the async DB call, and
    // using it alone caused a red flash on the selected option before the
    // correct green/red state rendered. Mirrors React StudyPage.jsx.
    final correctAnswer = reviewResult?.correctAnswer ?? card.answer;
    final explanation = reviewResult?.explanation ?? card.explanation;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tags + Question
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tags row — includes the NEW/DUE filter pill (when a filter
              // is active) alongside the card's own tags.
              if ((card.tags != null && card.tags!.isNotEmpty) || filter != 'all')
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (filter != 'all')
                        TagPill(label: filter == 'new' ? 'New' : 'Due'),
                      if (card.tags != null && card.tags!.isNotEmpty)
                        ...card.tags!
                            .split(',')
                            .map((tag) => TagPill(label: tag.trim())),
                    ],
                  ),
                ),
              MarkdownText(
                data: card.question,
                style: context.textBody.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  height: 1.6,
                ),
              ),
              NoteImage(path: card.imagePath),
            ],
          ),
        ),
        // Options
        ...List.generate(4, (i) {
          final idx = i + 1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: StudyOptionButton(
              index: idx,
              label: options[i],
              isSelected: selectedOption == idx,
              isCorrect: correctAnswer == idx,
              showFeedback: answered,
              onTap: () => onOptionClick(idx),
            ),
          );
        }),
        // Explanation — shown after answering
        if (answered && explanation != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colors.cardBg,
                borderRadius: BorderRadius.circular(colors.borderRadius),
                border: Border.all(color: colors.borderColor, width: colors.borderWidth),
                boxShadow: colors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EXPLANATION',
                    // React ExplanationBox: text-xs bright green w500 tracking-wider
                    style: context.textTableHeader,
                  ),
                  const SizedBox(height: 4),
                  MarkdownText(
                    data: explanation,
                    style: context.textBody.copyWith(
                      fontSize: 15,
                      color: colors.textPrimary, // React: text-term-green
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
