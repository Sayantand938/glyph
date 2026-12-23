import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/components/app_card.dart';
import '../../../ui/tokens.dart';

/// A single deck card in the home grid.
///
/// Same brutalist card language as the rest of the app: 4px radius,
/// outline border, hard offset shadow, no ink splash — the strict
/// monochrome theme has no gray for a ripple to tint with. Layout
/// follows the home card comp: deck name on top, a "% LEARNED" line
/// with a segmented progress bar, and the backend-served TOTAL / NEW /
/// DUE counts as three bordered tiles along the bottom. Tile labels
/// sit above their values so the tiles survive narrow grid columns.
///
/// Hover lifts the card 2px up-left while the hard shadow stays put —
/// [AppCard]'s lift physics grows the shadow offset from 4px to 6px to
/// cancel the lift, so the gap between card and shadow widens (120ms
/// ease-out), with a click cursor.
class DeckCard extends StatelessWidget {
  const DeckCard({super.key, required this.summary, required this.onTap});

  final DeckSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // Learned fraction is backend-served data (learnedCount over
    // totalCount) — the UI only formats it, never derives counts.
    final learnedFraction = summary.totalCount == 0
        ? 0.0
        : summary.learnedCount / summary.totalCount;
    final learnedPct = (learnedFraction * 100).round();

    final captionStyle = textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: 1.0,
      color: scheme.onSurface.withValues(alpha: 0.7),
    );

    return AppCard(
      onTap: onTap,
      hoverLift: -2,
      // Explicit click cursor: the InkWell default
      // (adaptiveClickable) is the basic arrow on desktop.
      mouseCursor: SystemMouseCursors.click,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              summary.deck.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const Spacer(),
            Text('$learnedPct% LEARNED', style: captionStyle),
            const SizedBox(height: 8),
            _LearnedBar(fraction: learnedFraction),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _CountTile(
                    label: 'TOTAL',
                    value: summary.totalCount,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CountTile(
                    label: 'NEW',
                    value: summary.newCount,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CountTile(
                    label: 'DUE',
                    value: summary.dueCount,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The segmented learned-progress bar: five cells, each filling
/// proportionally as the learned fraction crosses its fifth.
class _LearnedBar extends StatelessWidget {
  const _LearnedBar({required this.fraction});

  /// Learned fraction of the deck's cards, 0..1.
  final double fraction;

  static const _segments = 5;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _segments; i++) ...[
          Expanded(
            child: _BarSegment(
              fill: (fraction * _segments - i).clamp(0.0, 1.0),
            ),
          ),
          if (i < _segments - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

/// One cell of the learned bar: an outlined track with a solid ink
/// fill from the left.
class _BarSegment extends StatelessWidget {
  const _BarSegment({required this.fill});

  final double fill;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 8,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: fill,
          child: Container(
            decoration: BoxDecoration(
              color: scheme.onSurface,
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
          ),
        ),
      ),
    );
  }
}

/// One bordered count tile: small caps label over a bold value.
class _CountTile extends StatelessWidget {
  const _CountTile({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: scheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$value',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
