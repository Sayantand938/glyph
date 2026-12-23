import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_state.dart';
import 'deck_card.dart';

/// Deck grid: loading spinner, error state, empty state, or the deck
/// cards. Cards flow three per row on wide layouts, two on medium
/// widths and one on compact widths, so a card never gets too narrow
/// for its name and counts.
class DeckGrid extends StatelessWidget {
  const DeckGrid({
    super.key,
    required this.decks,
    required this.loading,
    required this.error,
    required this.onDeckTap,
    this.onRetry,
    this.onAddDeck,
    this.query = '',
  });

  final List<DeckSummary> decks;
  final bool loading;
  final String? error;
  final ValueChanged<DeckSummary> onDeckTap;

  /// Retries the failed load. When null, the error state shows no
  /// retry button.
  final VoidCallback? onRetry;

  /// Opens the add-deck surface from the empty state's action button.
  final VoidCallback? onAddDeck;

  /// The active search query. When non-empty and [decks] is empty,
  /// the empty state reads as "no matches" instead of "no decks".
  final String query;

  /// Cards per row for the available width. Three columns need room
  /// for the name plus the TOTAL / NEW / DUE line; below that the
  /// grid degrades to two, then one.
  static int crossAxisCountFor(double width) {
    if (width >= 640) return 3;
    if (width >= 400) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (loading) {
      return Center(
        child: CircularProgressIndicator(color: scheme.onSurface),
      );
    }
    if (error != null) {
      return ErrorState(
        title: 'Could not load decks',
        message: error!,
        onRetry: onRetry,
      );
    }
    if (decks.isEmpty) {
      if (query.isNotEmpty) {
        return EmptyState(
          icon: Icons.search_off_outlined,
          title: 'No matches',
          subtitle: 'No decks match "$query".',
        );
      }
      return EmptyState(
        icon: Icons.table_rows_outlined,
        title: 'No decks yet',
        subtitle: 'Create your first deck to start collecting notes.',
        actionLabel: onAddDeck != null ? 'Create deck' : null,
        onAction: onAddDeck,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        return Padding(
          // Room for the card hover lift (2px up-left) and the
          // deepened hard shadow (6px down-right) so neither clips
          // at the grid's outer edges.
          padding: const EdgeInsets.only(
            left: 2,
            top: 2,
            right: 6,
            bottom: 6,
          ),
          child: GridView.builder(
            itemCount: decks.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCountFor(constraints.maxWidth),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              // Fixed tile height: name (up to 2 lines) on top, learned
              // bar and count tiles anchored at the bottom, with slack
              // for wrapped content.
              mainAxisExtent: 200,
            ),
            itemBuilder: (context, index) {
              final summary = decks[index];
              return DeckCard(
                summary: summary,
                onTap: () => onDeckTap(summary),
              );
            },
          ),
        );
      },
    );
  }
}
