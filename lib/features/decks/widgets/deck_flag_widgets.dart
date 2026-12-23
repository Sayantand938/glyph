import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';
import '../../../ui/tokens.dart';

/// The Flags stat card: a chip per flag — color block plus count —
/// in a grid that exactly fills the card width.
class FlagsCard extends StatelessWidget {
  const FlagsCard({super.key, required this.counts});

  final Map<CardFlag, int> counts;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: scheme.onSurface),
        boxShadow: hardShadow(scheme),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Flags',
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 12,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          FlagGrid(counts: counts),
        ],
      ),
    );
  }
}

/// The flag chip grid: the flags as equal-width cells in rows of
/// three, exactly filling the card width so no row leaves dead space
/// on the right. The column count is fixed rather than measured: the
/// stat row's IntrinsicHeight cannot pass intrinsic dimensions through
/// a LayoutBuilder, and three columns fit the card at every window
/// breakpoint.
class FlagGrid extends StatelessWidget {
  const FlagGrid({super.key, required this.counts});

  final Map<CardFlag, int> counts;

  static const _cols = 3;
  static const _spacing = 8.0;

  @override
  Widget build(BuildContext context) {
    final flags = [
      for (final flag in CardFlag.values)
        if (flag != CardFlag.none) flag,
    ];
    if (flags.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < flags.length; i += _cols) ...[
          if (i > 0) const SizedBox(height: _spacing),
          Row(
            children: [
              for (var j = i; j < i + _cols && j < flags.length; j++) ...[
                if (j > i) const SizedBox(width: _spacing),
                Expanded(
                  child: FlagChip(
                    flag: flags[j],
                    count: counts[flags[j]] ?? 0,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// One flag chip: the flag's color block (the user-approved
/// monochrome exception, shared with browse via FlagBadge) plus its
/// count, centered in the cell.
class FlagChip extends StatelessWidget {
  const FlagChip({
    super.key,
    required this.flag,
    required this.count,
  });

  final CardFlag flag;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      key: ValueKey('flag-chip-${flag.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: scheme.onSurface.withValues(alpha: 0.35)),
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FlagBadge(flag: flag),
            const SizedBox(width: 6),
            Text(
              '$count',
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
