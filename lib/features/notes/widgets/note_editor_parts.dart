import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';
import '../../../ui/tokens.dart';

/// Uppercase section label with a right-aligned muted hint — the
/// app's stat-group header style (11px, w600, 1.32 letter-spacing,
/// ink 0.6). The hint ellipsizes on narrow widths instead of
/// overflowing.
class NoteSectionHeader extends StatelessWidget {
  const NoteSectionHeader({super.key, required this.label, this.hint});

  final String label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.32,
              color: ink.withValues(alpha: 0.6),
            ),
          ),
          if (hint case final h?) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                h,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: ink.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A `#tag` chip in the app's flag-chip style: canvas fill, 3px
/// radius, subtle ink border.
class NoteTagChip extends StatelessWidget {
  const NoteTagChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: ink.withValues(alpha: 0.35)),
      ),
      child: Text('#$label', style: TextStyle(fontSize: 12, color: ink)),
    );
  }
}

/// A keyboard-key cap for the shortcut hint row.
class NoteKbd extends StatelessWidget {
  const NoteKbd(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: ink.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, color: ink.withValues(alpha: 0.6)),
      ),
    );
  }
}

/// One option card in the note editor preview: canvas with an ink
/// border and hard shadow; the correct option inverts to solid ink
/// with canvas text.
class NotePreviewOption extends StatelessWidget {
  const NotePreviewOption({
    super.key,
    required this.index,
    required this.text,
    required this.isCorrect,
  });

  final int index;
  final String text;
  final bool isCorrect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final canvas = scheme.surface;
    final fg = isCorrect ? canvas : ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isCorrect ? ink : canvas,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: ink, width: isCorrect ? 2 : 1),
        // An ink-filled (correct) card can't cast an ink shadow — it
        // would merge into the fill — so it casts a gray-tone shadow.
        boxShadow: isCorrect ? hardShadowGray(scheme) : hardShadow(scheme),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$index.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: fg.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: RichContent(
              text: text.trim().isEmpty ? 'Option $index' : text,
              textStyle: TextStyle(
                fontSize: 15,
                height: 1.5,
                fontWeight: isCorrect ? FontWeight.w600 : FontWeight.w400,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
