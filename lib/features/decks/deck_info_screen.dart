import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/flag_badge.dart';
import '../../shared/widgets/grid_background.dart';
import '../../ui/components/app_button.dart';
import '../../ui/components/app_icon_button.dart';
import '../../ui/components/app_text_input_dialog.dart';
import '../../ui/tokens.dart';
import '../browse/browse_screen.dart';
import '../notes/note_editor_screen.dart';
import '../study/study_screen.dart';

/// Deck info screen — opened by tapping a deck on home.
///
/// Follows the deck comp: a topbar (back, title), the CARD STATES
/// group, an actions block under its own ACTIONS label (Study now,
/// Add note / Browse cards, Rename / Delete), then the remaining
/// grouped stat cards served by [GlyphBackend.getDeckStats]. The
/// deck's notes are NOT listed here — "Browse cards" pushes the
/// browse screen preset to this deck. Every data action goes through
/// the [GlyphBackend] contract; loading, empty and error states are
/// explicit.
class DeckInfoScreen extends StatefulWidget {
  const DeckInfoScreen({super.key, required this.backend, required this.deck});

  final GlyphBackend backend;
  final Deck deck;

  @override
  State<DeckInfoScreen> createState() => _DeckInfoScreenState();
}

class _DeckInfoScreenState extends State<DeckInfoScreen> {
  DeckStatsDetail? _stats;
  bool _loading = true;
  String? _error;

  /// Live deck name — updated by rename so the header, study screen,
  /// and editor routes all see the new name without a rebuild of the
  /// route's widget tree.
  late String _deckName = widget.deck.name;

  Deck get _currentDeck => Deck(
    id: widget.deck.id,
    name: _deckName,
    createdAt: widget.deck.createdAt,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stats = await widget.backend.getDeckStats(widget.deck.id);
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _loading = false;
      });
    } on ApiFailure catch (f) {
      if (!mounted) return;
      setState(() {
        _error = f.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load deck: $e';
        _loading = false;
      });
    }
  }

  /// Pushes the note editor in create mode. Pops with the created
  /// [Note] on success (null on cancel/back) — reload so the stats
  /// reflect it immediately.
  Future<void> _openAddNote() async {
    final note = await Navigator.of(context).push<Note>(
      MaterialPageRoute<Note>(
        builder: (_) =>
            NoteEditorScreen(backend: widget.backend, deckId: widget.deck.id),
      ),
    );
    if (note != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Note added')));
      await _load();
    }
  }

  /// Pushes the browse screen preset to this deck's notes, so the list
  /// opens scoped to this deck. Reload on return — notes may
  /// have been edited, flagged, or suspended from browse.
  Future<void> _openBrowse() async {
    // DSL filter: deck names with spaces need quotes.
    final query = _deckName.contains(' ')
        ? 'deck:"$_deckName"'
        : 'deck:$_deckName';
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BrowseScreen(backend: widget.backend, initialQuery: query),
      ),
    );
    await _load();
  }

  /// Pushes the study session. When it pops, reload — grading changes
  /// the deck's due counts.
  Future<void> _openStudy() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            StudyScreen(backend: widget.backend, deck: _currentDeck),
      ),
    );
    await _load();
  }

  /// Deck settings: rename through the contract, then reflect the new
  /// name in the header immediately.
  Future<void> _renameDeck() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AppTextInputDialog(
        title: 'Rename deck',
        hint: 'Deck name',
        initialText: _deckName,
        confirmLabel: 'Rename',
      ),
    );
    if (name == null || name.trim() == _deckName) return;
    try {
      final updated = await widget.backend.renameDeck(widget.deck.id, name);
      if (!mounted) return;
      setState(() => _deckName = updated.name);
    } on ApiFailure catch (f) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.message)));
    }
  }

  /// Deck settings: delete after explicit confirmation, then pop back
  /// to home (which reloads its deck list when this route returns).
  Future<void> _deleteDeck() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete deck?'),
        content: Text(
          '"$_deckName" and all its notes, cards, and review history '
          'will be permanently deleted.',
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(false),
          ),
          AppButton(
            label: 'Delete',
            onPressed: () => Navigator.of(context).pop(true),
            primary: true,
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.backend.deleteDeck(widget.deck.id);
    } on ApiFailure catch (f) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.message)));
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GridBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // The topbar keeps the outer padding; the scroll
                        // view below spans the full width, so hover lifts
                        // and hard shadows paint into the slack instead
                        // of clipping at the viewport edge.
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            isWide ? 32 : 20,
                            isWide ? 28 : 16,
                            isWide ? 32 : 20,
                            0,
                          ),
                          child: _topbar(scheme, textTheme, isWide: isWide),
                        ),
                        SizedBox(height: isWide ? 28 : 20),
                        Expanded(
                          child: _body(
                            scheme,
                            textTheme,
                            windowWidth: constraints.maxWidth,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Topbar per the comp: bare back button and the deck title.
  /// Rename / delete live in the actions column below — no kebab here.
  Widget _topbar(
    ColorScheme scheme,
    TextTheme textTheme, {
    required bool isWide,
  }) {
    return Row(
      children: [
        AppIconButton(
          icon: Icons.arrow_back,
          tooltip: 'Back',
          bordered: false,
          onTap: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            _deckName,
            overflow: TextOverflow.ellipsis,
            style: (isWide ? textTheme.headlineLarge : textTheme.headlineMedium)
                ?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.02 * 28,
                  color: scheme.onSurface,
                ),
          ),
        ),
      ],
    );
  }

  Widget _body(
    ColorScheme scheme,
    TextTheme textTheme, {
    required double windowWidth,
  }) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: scheme.onSurface));
    }
    if (_error != null) {
      return ErrorState(
        title: 'Could not load deck',
        message: _error!,
        onRetry: _load,
      );
    }

    final stats = _stats;
    // The whole page scrolls as one: actions and stat groups share a
    // single scroll view so nothing is squeezed on small screens.
    // The viewport spans the full width (the outer padding moved
    // inside); the content keeps the topbar's horizontal inset, and
    // the viewport's extra width is slack that hover lifts and hard
    // shadows paint into instead of clipping at the edge. Extra
    // top/bottom room covers the scroll extremes.
    final h = windowWidth >= 600 ? 32.0 : 20.0;
    final groups = stats == null
        ? <Widget>[]
        : _statGroups(scheme, textTheme, stats, windowWidth);
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(h, 2, h, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Card states lead the page; the actions block follows
            // under its own ACTIONS label; the remaining stat groups
            // come after it.
            if (groups.isNotEmpty) groups.first,
            _actions(scheme, textTheme),
            ...groups.skip(1),
          ],
        ),
      ),
    );
  }

  /// The actions block per the comp, under its own ACTIONS label:
  /// full-width Study now, then two two-column rows (Add note /
  /// Browse cards, Rename / Delete). Sits between the CARD STATES
  /// group and the remaining stat groups.
  Widget _actions(ColorScheme scheme, TextTheme textTheme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _groupLabel(scheme, textTheme, 'ACTIONS'),
          AppButton(
            label: 'Study now',
            icon: Icons.play_arrow,
            onPressed: _openStudy,
            primary: true,
            height: 54,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Add note',
                  icon: Icons.add,
                  onPressed: _openAddNote,
                  borderWidth: 2,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppButton(
                  label: 'Browse cards',
                  icon: Icons.format_list_bulleted,
                  onPressed: _openBrowse,
                  borderWidth: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Rename deck',
                  icon: Icons.edit_outlined,
                  onPressed: _renameDeck,
                  height: 42,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  background: scheme.surfaceContainer,
                  borderWidth: 2,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppButton(
                  label: 'Delete deck',
                  icon: Icons.delete_outline,
                  onPressed: _deleteDeck,
                  height: 42,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  foreground: scheme.error,
                  borderWidth: 2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The grouped stats dashboard per the comp: five labeled groups of
  /// stat cards, served by [GlyphBackend.getDeckStats], returned as a
  /// list so the body can interleave the actions block after the first
  /// group (CARD STATES). Cards in a row stretch to the tallest, so
  /// heights stay even without fixed extents (the flags card wraps its
  /// chips on narrow widths).
  List<Widget> _statGroups(
    ColorScheme scheme,
    TextTheme textTheme,
    DeckStatsDetail stats,
    double windowWidth,
  ) {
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

    Widget card(String key, String label, String value) => _StatCard(
      key: Key('stat_$key'),
      valueKey: Key('stat_value_$key'),
      scheme: scheme,
      textTheme: textTheme,
      label: label,
      value: value,
    );

    return [
      _statGroup(
        scheme,
        textTheme,
        label: 'CARD STATES',
        cols: cols(4),
        cards: [
          card('new', 'New', '${stats.newCount}'),
          card('learning', 'Learning', '${stats.learningCount}'),
          card('review', 'Review', '${stats.reviewCount}'),
          card('relearning', 'Relearning', '${stats.relearningCount}'),
        ],
      ),
      _statGroup(
        scheme,
        textTheme,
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
      _statGroup(
        scheme,
        textTheme,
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
      _statGroup(
        scheme,
        textTheme,
        label: 'ACTIVITY & RETENTION',
        cols: cols(3),
        cards: [
          card('reviews_7d', 'Reviews (7d)', '${stats.reviewsLast7Days}'),
          card('reviews_30d', 'Reviews (30d)', '${stats.reviewsLast30Days}'),
          card('retention', 'Retention', pct(stats.retentionRate)),
        ],
      ),
      _statGroup(
        scheme,
        textTheme,
        label: 'EXCEPTIONS & FLAGS',
        cols: cols(3),
        cards: [
          card('suspended', 'Suspended', '${stats.suspendedCount}'),
          card('leeches', 'Leeches', '${stats.leechCount}'),
          _FlagsCard(scheme, textTheme, stats.flagCounts),
        ],
      ),
    ];
  }

  /// The uppercase caption over a labeled group — shared by the stat
  /// groups and the actions block so every section reads the same.
  Widget _groupLabel(ColorScheme scheme, TextTheme textTheme, String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.32,
          color: scheme.onSurface,
        ),
      ),
    );
  }

  /// One labeled group: uppercase caption over rows of stat cards.
  Widget _statGroup(
    ColorScheme scheme,
    TextTheme textTheme, {
    required String label,
    required int cols,
    required List<Widget> cards,
  }) {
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
          _groupLabel(scheme, textTheme, label),
          ...rows,
        ],
      ),
    );
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}

/// One stat card per the comp: surface fill, full-ink 1px border,
/// the app's diagonal hard shadow, small muted label over a bold value.
class _StatCard extends StatelessWidget {
  const _StatCard({
    super.key,
    required this.valueKey,
    required this.scheme,
    required this.textTheme,
    required this.label,
    required this.value,
  });

  final Key valueKey;
  final ColorScheme scheme;
  final TextTheme textTheme;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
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

/// The Flags stat card: a chip per flag — color block plus count —
/// in a grid that exactly fills the card width (no dead space on the
/// right of a row), collapsing to fewer columns on narrow cards.
class _FlagsCard extends StatelessWidget {
  const _FlagsCard(this.scheme, this.textTheme, this.counts);

  final ColorScheme scheme;
  final TextTheme textTheme;
  final Map<CardFlag, int> counts;

  @override
  Widget build(BuildContext context) {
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
          _FlagGrid(scheme: scheme, textTheme: textTheme, counts: counts),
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
/// breakpoint (cells stay >= 65px wide, enough for the chip content).
class _FlagGrid extends StatelessWidget {
  const _FlagGrid({
    required this.scheme,
    required this.textTheme,
    required this.counts,
  });

  final ColorScheme scheme;
  final TextTheme textTheme;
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
                  child: _FlagChip(
                    scheme: scheme,
                    textTheme: textTheme,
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
/// count, centered in the cell so stretched chips read as deliberate
/// segments.
class _FlagChip extends StatelessWidget {
  const _FlagChip({
    required this.scheme,
    required this.textTheme,
    required this.flag,
    required this.count,
  });

  final ColorScheme scheme;
  final TextTheme textTheme;
  final CardFlag flag;
  final int count;

  @override
  Widget build(BuildContext context) {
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
