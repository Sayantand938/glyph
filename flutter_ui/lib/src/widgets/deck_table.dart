import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'app_icon.dart';

/// Deck table — header row + clickable data rows + empty state.
/// Columns: Deck Name | Total | New | Due
/// Total shows real note count. New/Due are stubs until SRS lands.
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
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.zinc800),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          const Divider(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: AppColors.zinc900,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text('DECK NAME', style: AppText.tableHeader)),
          Expanded(
            child: Text('TOTAL', textAlign: TextAlign.center, style: AppText.tableHeader),
          ),
          Expanded(
            child: Text('NEW', textAlign: TextAlign.center, style: AppText.tableHeader),
          ),
          Expanded(
            child: Text('DUE', textAlign: TextAlign.center, style: AppText.tableHeader),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (loading) return const _LoadingRows();
    if (decks.isEmpty) return _EmptyState(query: query);

    return ListView.separated(
      itemCount: decks.length,
      separatorBuilder: (_, _) => const Divider(),
      itemBuilder: (context, index) {
        final deck = decks[index];
        return _DeckRow(deck: deck, onTap: () => onDeckClick?.call(deck));
      },
    );
  }
}

class _DeckRow extends StatelessWidget {
  final DeckWithCount deck;
  final VoidCallback? onTap;

  const _DeckRow({required this.deck, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: AppColors.zinc900.withValues(alpha: 0.5),
        highlightColor: AppColors.zinc800.withValues(alpha: 0.5),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  deck.deck.name,
                  style: AppText.body,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Total = real note count. New/Due = stubs until SRS lands.
              Expanded(
                child: Text('${deck.noteCount}', textAlign: TextAlign.center, style: AppText.bodyMuted),
              ),
              Expanded(
                child: Text('0', textAlign: TextAlign.center, style: AppText.bodyMuted),
              ),
              Expanded(
                child: Text('0', textAlign: TextAlign.center, style: AppText.bodyMuted),
              ),
            ],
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
    return FadeTransition(
      opacity: Tween(begin: 0.3, end: 0.6).animate(_controller),
      child: FractionallySizedBox(
        widthFactor: widget.width,
        alignment: Alignment.centerLeft,
        child: Container(
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.zinc800,
            borderRadius: BorderRadius.circular(4),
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
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const AppIcon(
            AppIconName.inbox,
            size: 48,
            color: AppColors.zinc700,
          ),
          const SizedBox(height: 8),
          Text(
            query.isEmpty ? 'No decks yet' : 'No results for "$query"',
            style: AppText.bodyFaint,
          ),
        ],
      ),
    );
  }
}
