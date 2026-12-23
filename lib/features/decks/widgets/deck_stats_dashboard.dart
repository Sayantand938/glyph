import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/tokens.dart';
import 'deck_flag_widgets.dart';
import 'deck_section_label.dart';

/// The grouped stats dashboard on the deck info screen: five labeled
/// groups of stat cards served by [GlyphBackend.getDeckStats].
///
/// [afterFirstGroup] is inserted between the first group (CARD
/// STATES) and the rest — the deck info screen uses this to place the
/// actions block there. Cards in a row stretch to the tallest, so
/// heights stay even without fixed extents (the flags card wraps its
/// chips on narrow widths).
class DeckStatsDashboard extends StatelessWidget {
  const DeckStatsDashboard({
    super.key,
    required this.stats,
    required this.windowWidth,
    this.afterFirstGroup,
  });

  final DeckStatsDetail stats;
  final double windowWidth;

  /// Optional widget inserted after the first stat group.
  final Widget? afterFirstGroup;

  static String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    String num(double? v, {String suffix = ''}) =>
        v == null ? '—' : '${v.toStringAsFixed(1)}$suffix';
    String pct(double? v) => v == null ? '—' : '${(v * 100).round()}%';
    final nextDue = stats.nextDueAt?.toLocal();
    final nextDueText = nextDue == null
        ? '—'
        : '${nextDue.year}-${_two(nextDue.month)}-${_two(nextDue.day)}';

    int cols(int wide) {
      if (windowWidth >= 820) return wide;
      if (windowWidth >= 560) return 2;
      return 1;
    }

    Widget card(String key, String label, String value) => StatCard(
          key: Key('stat_$key'),
          valueKey: Key('stat_value_$key'),
          label: label,
          value: value,
        );

    final groups = [
      StatGroup(
        label: 'CARD STATES',
        cols: cols(4),
        cards: [
          card('new', 'New', '${stats.newCount}'),
          card('learning', 'Learning', '${stats.learningCount}'),
          card('review', 'Review', '${stats.reviewCount}'),
          card('relearning', 'Relearning', '${stats.relearningCount}'),
        ],
      ),
      StatGroup(
        label: 'QUEUE & SCHEDULE',
        cols: cols(3),
        cards: [
          card('due_today', 'Due today', '${stats.dueTodayCount}'),
          card('next_due', 'Next due', nextDueText),
          card(
            'totals',
            'Total notes / cards',
            '${stats.totalNotes} / ${stats.totalCards}',
          ),
        ],
      ),
      StatGroup(
        label: 'MEMORY & FSRS',
        cols: cols(3),
        cards: [
          card(
            'avg_stability',
            'Avg stability',
            num(stats.avgStability, suffix: 'd'),
          ),
          card('avg_difficulty', 'Avg difficulty', num(stats.avgDifficulty)),
          card('avg_recall', 'Avg recall', pct(stats.avgRetrievability)),
        ],
      ),
      StatGroup(
        label: 'ACTIVITY & RETENTION',
        cols: cols(3),
        cards: [
          card('reviews_7d', 'Reviews (7d)', '${stats.reviewsLast7Days}'),
          card('reviews_30d', 'Reviews (30d)', '${stats.reviewsLast30Days}'),
          card('retention', 'Retention', pct(stats.retentionRate)),
        ],
      ),
      StatGroup(
        label: 'EXCEPTIONS & FLAGS',
        cols: cols(3),
        cards: [
          card('suspended', 'Suspended', '${stats.suspendedCount}'),
          card('leeches', 'Leeches', '${stats.leechCount}'),
          FlagsCard(counts: stats.flagCounts),
        ],
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        groups.first,
        ...[afterFirstGroup].whereType<Widget>(),
        ...groups.skip(1),
      ],
    );
  }
}

/// One labeled group: uppercase caption over rows of stat cards.
/// Cards in a row stretch to the tallest via [IntrinsicHeight].
class StatGroup extends StatelessWidget {
  const StatGroup({
    super.key,
    required this.label,
    required this.cols,
    required this.cards,
  });

  final String label;
  final int cols;
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < cards.length; i += cols) {
      final chunk = cards.sublist(
        i,
        i + cols > cards.length ? cards.length : i + cols,
      );
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 12));
      rows.add(
        // IntrinsicHeight bounds the row so crossAxisAlignment.stretch
        // can equalize card heights inside the unbounded scroll view —
        // and lets the flags card grow when its chip grid adds rows.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < chunk.length; j++) ...[
                if (j > 0) const SizedBox(width: 12),
                Expanded(child: chunk[j]),
              ],
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DeckSectionLabel(label),
          ...rows,
        ],
      ),
    );
  }
}

/// One stat card: surface fill, full-ink 1px border, the app's
/// diagonal hard shadow, small muted label over a bold value.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.valueKey,
    required this.label,
    required this.value,
  });

  final Key valueKey;
  final String label;
  final String value;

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
            label,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 12,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            key: valueKey,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
