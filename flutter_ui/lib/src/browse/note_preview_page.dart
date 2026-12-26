import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/markdown_text.dart';
import '../widgets/note_image.dart';
import '../widgets/tag_pill.dart';
import '../study/study_option_button.dart';

/// Note preview page — study-mode dry run of a single card.
/// Full page pushed from Browse via the note kebab menu (replaces the old
/// modal dialog). Shows the card exactly as it appears in a study session:
/// tags, question, option buttons, answer hidden. Tapping an option reveals
/// correct/wrong feedback + explanation. Pure local state — does not affect
/// FSRS scheduling. Mirrors React's NotePreviewPage.jsx.
class NotePreviewPage extends StatefulWidget {
  final Deck deck;
  final Note note;

  const NotePreviewPage({super.key, required this.deck, required this.note});

  @override
  State<NotePreviewPage> createState() => _NotePreviewPageState();
}

class _NotePreviewPageState extends State<NotePreviewPage> {
  int? _selectedOption;
  bool _answered = false;

  void _handleOptionTap(int idx) {
    if (_answered) return;
    setState(() {
      _selectedOption = idx;
      _answered = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final note = widget.note;
    final options = [note.option1, note.option2, note.option3, note.option4];
    final tags = note.tags != null
        ? note.tags!.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList()
        : <String>[];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 768),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context, colors),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Tags — same as study card
                          if (tags.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: tags.map((tag) => TagPill(label: tag)).toList(),
                              ),
                            ),
                          // Question — same as study card (StudyCardView)
                          MarkdownText(
                            data: note.question,
                            style: context.textBody.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              height: 1.6,
                            ),
                          ),
                          NoteImage(path: note.imagePath),
                          const SizedBox(height: 16),
                          // Options — same StudyOptionButton as study, local dry-run state
                          ...List.generate(4, (i) {
                            final idx = i + 1;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: StudyOptionButton(
                                index: idx,
                                label: options[i],
                                isSelected: _selectedOption == idx,
                                isCorrect: note.answer == idx,
                                showFeedback: _answered,
                                onTap: () => _handleOptionTap(idx),
                              ),
                            );
                          }),
                          // Explanation after answering — same as study card
                          if (_answered && note.explanation != null && note.explanation!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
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
                                    Text('EXPLANATION', style: context.textTableHeader),
                                    const SizedBox(height: 4),
                                    MarkdownText(
                                      data: note.explanation!,
                                      style: context.textBody.copyWith(
                                        fontSize: 15,
                                        color: colors.textPrimary,
                                        height: 1.6,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Header — mirrors BrowsePage._buildHeader (back button + title + subtitle).
  Widget _buildHeader(BuildContext context, AppThemeColors colors) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.borderColor, width: colors.borderWidth),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: AppIcon(AppIconName.arrowLeft, size: 20, color: colors.textPrimary),
            style: IconButton.styleFrom(
              foregroundColor: colors.textPrimary,
              backgroundColor: colors.surfaceBg,
              hoverColor: colors.cardBgHover,
              highlightColor: colors.cardBgHover,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(colors.borderRadius),
                side: BorderSide(color: colors.borderColor, width: colors.borderWidth),
              ),
              fixedSize: const Size(44, 44),
              minimumSize: const Size(44, 44),
              maximumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
            ),
            tooltip: 'Back',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Preview', style: context.textBrand, overflow: TextOverflow.ellipsis),
                Text(
                  widget.deck.name,
                  style: context.textBody, // React: text-sm text-term-green
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
