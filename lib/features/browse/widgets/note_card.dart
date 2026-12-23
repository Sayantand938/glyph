import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/flag_badge.dart';
import '../../../shared/widgets/rich_content.dart';
import '../../../ui/components/app_card.dart';
import '../../../ui/tokens.dart';

/// A full note card in browse results — the whole note, no tap-through
/// needed: deck name and status in the header, then the question, the
/// options with the correct one marked, the explanation and the tags.
///
/// The shell is the shared [AppCard] (canvas fill, outline, hard
/// shadow, no ink splash); this widget owns only the note layout.
/// [trailing] sits in the header — browse passes the kebab action menu,
/// or a checkbox in select mode. [onTap] makes the whole card tappable
/// (the select-mode toggle), [onLongPress] enters select mode from a
/// card, and [selected] draws the heavy border. [optionCount] comes
/// from the backend's [Limits.answerOptionCount] — never mirrored here.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.browseNote,
    required this.optionCount,
    this.selected = false,
    this.trailing,
    this.onTap,
    this.onLongPress,
  });

  final BrowseNote browseNote;

  /// How many options to render, from the backend's [Limits].
  final int optionCount;
  final bool selected;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final note = browseNote.note;
    final options = note.options.take(optionCount).toList();

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      borderColor: selected ? scheme.onSurface : scheme.outlineVariant,
      borderWidth: selected ? AppTokens.borderHeavy : AppTokens.borderThin,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    browseNote.deckName,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface.withValues(alpha: 0.45),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (browseNote.suspended) ...[
                  const SizedBox(width: 8),
                  Text(
                    'suspended',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ),
                ],
                if (browseNote.flag != CardFlag.none) ...[
                  const SizedBox(width: 8),
                  FlagBadge(flag: browseNote.flag),
                ],
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: 8),
            RichContent(
              text: note.question,
              selectable: false,
              textStyle: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < options.length; i++) ...[
              _option(
                scheme,
                textTheme,
                number: i + 1,
                text: options[i],
                correct: note.answer == i + 1,
              ),
              if (i < options.length - 1) const SizedBox(height: 8),
            ],
            if (note.explanation.isNotEmpty) ...[
              const SizedBox(height: 20),
              _label(scheme, textTheme, 'Explanation'),
              const SizedBox(height: 6),
              RichContent(
                text: note.explanation,
                selectable: false,
                textStyle: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ],
            if (note.tags.isNotEmpty) ...[
              const SizedBox(height: 20),
              _label(scheme, textTheme, 'Tags'),
              const SizedBox(height: 6),
              Text(
                note.tags,
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _label(ColorScheme scheme, TextTheme textTheme, String text) {
    return Text(
      text,
      style: textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface.withValues(alpha: 0.7),
      ),
    );
  }

  /// One answer option. The correct option inverts to the primary
  /// palette with a check icon — the only emphasis the monochrome
  /// theme allows.
  Widget _option(
    ColorScheme scheme,
    TextTheme textTheme, {
    required int number,
    required String text,
    required bool correct,
  }) {
    final background = correct ? scheme.primary : scheme.surface;
    final foreground = correct ? scheme.onPrimary : scheme.onSurface;
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(
          color: correct ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (correct) ...[
            Icon(Icons.check, size: 16, color: foreground),
            const SizedBox(width: 8),
          ],
          // The number stays outside the rich text — a leading "1."
          // inside markdown would be parsed as an ordered list.
          Text(
            '$number.',
            style: textTheme.bodyMedium?.copyWith(
              color: foreground,
              fontWeight: correct ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: RichContent(
              text: text,
              selectable: false,
              textStyle: textTheme.bodyMedium?.copyWith(
                color: foreground,
                fontWeight: correct ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
