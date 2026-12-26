import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/markdown_text.dart';
import '../widgets/note_image.dart';
import '../widgets/tag_pill.dart';
import 'state_badge.dart';

/// A single note card in the browse list.
/// Shows tags, state badge, kebab menu, question, options (correct highlighted), explanation.
class BrowseNoteCard extends StatelessWidget {
  final Note note;
  final VoidCallback onPreview;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const BrowseNoteCard({
    super.key,
    required this.note,
    required this.onPreview,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final options = [note.option1, note.option2, note.option3, note.option4];
    final tags = note.tags != null
        ? note.tags!.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList()
        : <String>[];

    return Container(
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
          // Top row: tags + state badge + kebab menu
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tags
                      .map((tag) => TagPill(label: tag, fontSize: 14))
                      .toList(),
                ),
              ),
              const SizedBox(width: 8),
              NoteStateBadge(note: note),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                icon: AppIcon(AppIconName.kebab, size: 16, color: colors.textPrimary),
                color: colors.cardBg,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(colors.borderRadius),
                  side: BorderSide(color: colors.borderColor, width: colors.borderWidth),
                ),
                tooltip: 'Note options',
                onSelected: (value) {
                  if (value == 'preview') onPreview();
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'preview',
                    child: Row(
                      children: [
                        AppIcon(AppIconName.eye, size: 16, color: colors.textSecondary),
                        const SizedBox(width: 10),
                        Text('Preview', style: context.textBody),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        AppIcon(AppIconName.pencil, size: 16, color: colors.textSecondary),
                        const SizedBox(width: 10),
                        Text('Edit', style: context.textBody),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        AppIcon(AppIconName.trash, size: 16, color: colors.accentError),
                        const SizedBox(width: 10),
                        Text(
                          'Delete',
                          style: context.textBody.copyWith(color: colors.accentError),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Question
          MarkdownText(
            data: note.question,
            style: context.textBody.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              height: 1.6,
            ),
          ),
          NoteImage(path: note.imagePath),
          const SizedBox(height: 8),
          // Options — vertical list, correct one highlighted
          ...List.generate(4, (i) {
            final idx = i + 1;
            final isCorrect = note.answer == idx;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isCorrect
                      ? const Color(0x0F00FF41) // React: bg-term-green/6 (6%)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(colors.borderRadius * 0.75),
                  border: Border.all(
                    color: isCorrect ? colors.textPrimary : colors.borderColor,
                    width: colors.borderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: isCorrect
                            ? colors.textPrimary // filled bright green for correct
                            : colors.surfaceBg, // dark surface for normal
                        borderRadius: BorderRadius.circular(colors.borderRadius * 0.5),
                        border: Border.all(
                          color: isCorrect ? colors.textPrimary : colors.borderColor,
                          width: colors.borderWidth,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '$idx',
                          style: context.textBodyFaint.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isCorrect
                                ? const Color(0xFF000000) // black text on green
                                : colors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MarkdownText(
                        data: options[i],
                        style: context.textBody.copyWith(
                          fontSize: 14,
                          color: colors.textPrimary,
                          height: 1.5,
                        ),
                      ),
                    ),
                    if (isCorrect)
                      Text(
                        '✓',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
          // Explanation
          if (note.explanation != null && note.explanation!.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: colors.borderColor,
                    width: colors.borderWidth,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EXPLANATION',
                    style: context.textBodyFaint.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.6,
                      color: colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  MarkdownText(
                    data: note.explanation!,
                    style: context.textBody.copyWith(
                      fontSize: 14,
                      color: colors.textPrimary,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
