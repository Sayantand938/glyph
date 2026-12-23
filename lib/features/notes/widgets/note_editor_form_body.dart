import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';
import 'note_editor_parts.dart';
import 'note_tags_field.dart';
import 'option_row.dart';

/// The editable form body of the note editor: question, options with
/// answer picker, explanation, tags with autocomplete, and the
/// Cancel/Save button row with the Ctrl+Enter hint.
///
/// Stateless — the parent [NoteEditorForm] owns all controllers and
/// state, passing them down as parameters.
class NoteEditorFormBody extends StatelessWidget {
  const NoteEditorFormBody({
    super.key,
    required this.questionController,
    required this.questionFocusNode,
    required this.optionControllers,
    required this.optionFocusNodes,
    required this.explanationController,
    required this.explanationFocusNode,
    required this.tagsController,
    required this.tagsFocusNode,
    required this.allTags,
    required this.answer,
    required this.onAnswerChanged,
    required this.errors,
    required this.generalError,
    required this.submitting,
    required this.limits,
    required this.isEditMode,
    required this.wide,
    required this.onSubmit,
    required this.onCancel,
  });

  final TextEditingController questionController;
  final FocusNode questionFocusNode;
  final List<TextEditingController> optionControllers;
  final List<FocusNode> optionFocusNodes;
  final TextEditingController explanationController;
  final FocusNode explanationFocusNode;
  final TextEditingController tagsController;
  final FocusNode tagsFocusNode;
  final List<String> allTags;

  /// Which option is correct — 1-based.
  final int answer;
  final ValueChanged<int> onAnswerChanged;

  /// Per-field refusal messages, keyed by field name.
  final Map<String, String> errors;
  final String? generalError;
  final bool submitting;
  final Limits limits;
  final bool isEditMode;
  final bool wide;

  final VoidCallback onSubmit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final enabled = !submitting;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const NoteSectionHeader(label: 'QUESTION', hint: 'Required'),
        AppInput(
          controller: questionController,
          focusNode: questionFocusNode,
          hint: 'e.g., What is the time complexity of binary search on a sorted array?',
          errorText: errors['question'],
          maxLength: limits.noteFieldMaxLength,
          enabled: enabled,
          minLines: 3,
          maxLines: 6,
        ),
        const SizedBox(height: 22),
        const NoteSectionHeader(
          label: 'OPTIONS',
          hint: 'Click 1–4 to mark correct answer',
        ),
        for (var i = 0; i < optionControllers.length; i++) ...[
          OptionRow(
            index: i + 1,
            controller: optionControllers[i],
            focusNode: optionFocusNodes[i],
            isCorrect: answer == i + 1,
            onMarkCorrect: () => onAnswerChanged(i + 1),
            errorText: errors['option_${i + 1}'],
            maxLength: limits.noteFieldMaxLength,
            enabled: enabled,
          ),
          const SizedBox(height: 10),
        ],
        if (errors['answer'] case final answerError?)
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 4),
            child: Text(
              answerError,
              style: TextStyle(color: scheme.error, fontSize: 12),
            ),
          ),
        const SizedBox(height: 12),
        const NoteSectionHeader(label: 'EXPLANATION', hint: 'Optional'),
        AppInput(
          controller: explanationController,
          focusNode: explanationFocusNode,
          hint: 'Why is this option correct? Add a brief note or derivation...',
          errorText: errors['explanation'],
          maxLength: limits.noteFieldMaxLength,
          enabled: enabled,
          minLines: 4,
          maxLines: 10,
        ),
        const SizedBox(height: 22),
        const NoteSectionHeader(label: 'TAGS', hint: 'Comma-separated'),
        NoteTagsField(
          controller: tagsController,
          focusNode: tagsFocusNode,
          allTags: allTags,
          errorText: errors['tags'],
          maxLength: limits.noteTagsMaxLength,
          enabled: enabled,
        ),
        if (generalError case final error?) ...[
          const SizedBox(height: 16),
          Text(
            error,
            style: TextStyle(color: scheme.error, fontSize: 12),
          ),
        ],
        const SizedBox(height: 24),
        Container(height: 1, color: ink.withValues(alpha: 0.35)),
        const SizedBox(height: 20),
        Row(
          children: [
            if (wide) ...[
              const NoteKbd('Ctrl'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '+',
                  style: TextStyle(
                    color: ink.withValues(alpha: 0.35),
                    fontSize: 12,
                  ),
                ),
              ),
              const NoteKbd('Enter'),
              const SizedBox(width: 6),
              Text(
                'to save',
                style: TextStyle(
                  color: ink.withValues(alpha: 0.35),
                  fontSize: 12,
                ),
              ),
            ],
            const Spacer(),
            AppButton(
              label: 'Cancel',
              onPressed: submitting ? null : onCancel,
            ),
            const SizedBox(width: 10),
            AppButton(
              label: isEditMode ? 'Save' : 'Add',
              primary: true,
              onPressed: submitting ? null : onSubmit,
            ),
          ],
        ),
      ],
    );
  }
}
