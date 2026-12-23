import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';
import '../../../ui/tokens.dart';
import 'note_editor_parts.dart';

/// Live rich preview of the note being written: question, all options
/// as ink-bordered hard-shadow cards (the correct one inverted to
/// solid ink), the explanation in a left-accented card, and tag
/// chips. Rebuilds on every keystroke via the controllers as
/// listenables.
class NoteEditorPreview extends StatelessWidget {
  const NoteEditorPreview({
    super.key,
    required this.questionController,
    required this.optionControllers,
    required this.explanationController,
    required this.tagsController,
    required this.answer,
  });

  final TextEditingController questionController;
  final List<TextEditingController> optionControllers;
  final TextEditingController explanationController;
  final TextEditingController tagsController;

  /// Which option is correct — 1-based.
  final int answer;

  /// All tags currently entered, split on commas and trimmed.
  static List<String> parseTags(String text) {
    return text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final controllers = [
      questionController,
      ...optionControllers,
      explanationController,
      tagsController,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(controllers),
      builder: (context, _) {
        final question = questionController.text.trim();
        final explanation = explanationController.text.trim();
        final tags = parseTags(tagsController.text);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const NoteSectionHeader(
              label: 'CARD PREVIEW',
              hint: 'Correct answer highlighted',
            ),
            if (question.isEmpty)
              Text(
                'Your question will appear here...',
                style: TextStyle(
                  color: ink.withValues(alpha: 0.35),
                  fontSize: 15,
                ),
              )
            else
              RichContent(
                text: question,
                textStyle: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                  color: ink,
                ),
              ),
            const SizedBox(height: 20),
            for (var i = 0; i < optionControllers.length; i++) ...[
              NotePreviewOption(
                index: i + 1,
                text: optionControllers[i].text,
                isCorrect: answer == i + 1,
              ),
              const SizedBox(height: 10),
            ],
            if (explanation.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border(
                    top: BorderSide(color: ink),
                    right: BorderSide(color: ink),
                    bottom: BorderSide(color: ink),
                    left: BorderSide(color: ink, width: 3),
                  ),
                  boxShadow: hardShadow(scheme),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EXPLANATION',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.32,
                        color: ink.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    RichContent(
                      text: explanation,
                      textStyle: TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final t in tags) NoteTagChip(label: t)],
              ),
            ],
          ],
        );
      },
    );
  }
}
