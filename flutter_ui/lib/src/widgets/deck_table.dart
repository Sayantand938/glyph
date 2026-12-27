import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'app_icon.dart';

/// Deck table — header row + clickable data rows + empty state.
/// Columns: Deck Name | Total | New | Due
/// Rows are clickable — onDeckClick fires with the deck.
/// Mirrors React's DeckTable.jsx.
class DeckTable extends StatelessWidget {
  final List<DeckWithCount> decks;
  final bool loading;
  final String query;
  final void Function(DeckWithCount deck)? onDeckClick;

  const DeckTable({
    super.key,
    required this.decks,
    required this.loading,
    required this.query,
    this.onDeckClick,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    // React container: transparent bg (header/rows paint their own surface),
    // faint border, .glow outer shadow (inset shadow unsupported in Flutter).
    return Container(
      decoration: BoxDecoration(
        boxShadow: colors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(colors.borderRadius),
          side: BorderSide(color: colors.borderColor, width: colors.borderWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context),
            const Divider(),
            _buildBody(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colors = context.themeColors;
    final headerStyle = context.textTableHeader;
    return Container(
      color: colors.cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text('DECK NAME', style: headerStyle)),
          Expanded(
            child: Text('TOTAL', textAlign: TextAlign.center, style: headerStyle),
          ),
          Expanded(
            child: Text('NEW', textAlign: TextAlign.center, style: headerStyle),
          ),
          Expanded(
            child: Text('DUE', textAlign: TextAlign.center, style: headerStyle),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (loading) return const _LoadingRows();
    if (decks.isEmpty) return _EmptyState(query: query);

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: decks.length,
      separatorBuilder: (_, _) => const Divider(),
      itemBuilder: (context, index) {
        final deck = decks[index];
        return _DeckRow(deck: deck, onTap: () => onDeckClick?.call(deck));
      },
    );
  }
}

class _DeckRow extends StatefulWidget {
  final DeckWithCount deck;
  final VoidCallback? onTap;

  const _DeckRow({required this.deck, this.onTap});

  @override
  State<_DeckRow> createState() => _DeckRowState();
}

class _DeckRowState extends State<_DeckRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final rowBg = colors.surfaceBg;
    // React .btn row text: bold + 0.1em letter-spacing (1.6px)
    final rowTextStyle = context.textBody.copyWith(
      fontWeight: FontWeight.bold,
      letterSpacing: 1.6,
    );

    // Hover styles come from the theme's interaction-state tokens
    // (terminal_theme.dart) — same fill as buttons and icon buttons.
    final rowBorder = _hovered
        ? Border.all(color: colors.hoverBorder, width: colors.borderWidth)
        : Border.all(color: colors.borderColor, width: colors.borderWidth);
    final rowShadow = _hovered ? colors.hoverShadow : null;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        decoration: BoxDecoration(
          color: _hovered ? colors.hoverFill : rowBg,
          border: rowBorder,
          boxShadow: rowShadow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            hoverColor: Colors.transparent,
            highlightColor: colors.pressedFill.withValues(alpha: 0.5),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      widget.deck.deck.name.toUpperCase(),
                      style: rowTextStyle,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    child: Text('${widget.deck.noteCount}', textAlign: TextAlign.center, style: rowTextStyle),
                  ),
                  Expanded(
                    child: Text('${widget.deck.newCount}', textAlign: TextAlign.center, style: rowTextStyle),
                  ),
                  Expanded(
                    child: Text('${widget.deck.dueCount}', textAlign: TextAlign.center, style: rowTextStyle),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingRows extends StatelessWidget {
  const _LoadingRows();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 5,
      separatorBuilder: (_, _) => const Divider(),
      itemBuilder: (_, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Expanded(flex: 2, child: _Skeleton(width: 0.75)),
            Expanded(child: Center(child: _Skeleton(width: 0.33))),
            Expanded(child: Center(child: _Skeleton(width: 0.33))),
            Expanded(child: Center(child: _Skeleton(width: 0.33))),
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatefulWidget {
  final double width;

  const _Skeleton({required this.width});

  @override
  State<_Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<_Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    return FadeTransition(
      opacity: Tween(begin: 0.3, end: 0.6).animate(_controller),
      child: FractionallySizedBox(
        widthFactor: widget.width,
        alignment: Alignment.centerLeft,
        child: Container(
          height: 16,
          decoration: BoxDecoration(
            color: colors.surfaceBg,
            borderRadius: BorderRadius.circular(colors.borderRadius * 0.5),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String query;

  const _EmptyState({required this.query});

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    return Container(
      height: 200,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIcon(
            AppIconName.inbox,
            size: 48,
            color: colors.textMuted,
          ),
          const SizedBox(height: 8),
          Text(
            query.isEmpty ? 'No decks yet' : 'No results for "$query"',
            style: context.textBodyDim,
          ),
        ],
      ),
    );
  }
}
