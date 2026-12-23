import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';
import 'browse_row_menu.dart';
import 'note_card.dart';

/// The browse results area: loading spinner, error state, empty
/// state, or the list of note cards.
///
/// In select mode the whole card toggles selection and the trailing
/// becomes a checkbox; otherwise it carries the kebab action menu.
class BrowseContent extends StatelessWidget {
  const BrowseContent({
    super.key,
    required this.results,
    required this.loading,
    required this.error,
    required this.query,
    required this.optionCount,
    required this.selectionMode,
    required this.selectedCardIds,
    required this.onRetry,
    required this.onToggleSelect,
    required this.onEnterSelectMode,
    required this.onRowAction,
  });

  final List<BrowseNote> results;
  final bool loading;
  final String? error;
  final String query;
  final int optionCount;
  final bool selectionMode;
  final Set<int> selectedCardIds;

  final VoidCallback onRetry;
  final ValueChanged<BrowseNote> onToggleSelect;
  final ValueChanged<BrowseNote> onEnterSelectMode;
  final void Function(String action, BrowseNote note) onRowAction;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return ErrorState(
        title: 'Could not load notes',
        message: error!,
        onRetry: onRetry,
      );
    }
    if (results.isEmpty) {
      final q = query.trim();
      return EmptyState(
        icon: Icons.search_off_outlined,
        title: q.isNotEmpty ? 'No results' : 'No notes yet',
        subtitle: q.isNotEmpty
            ? 'No notes match the current query.'
            : 'Notes you add to any deck will show up here.',
      );
    }
    return _resultList(context);
  }

  Widget _resultList(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView.separated(
      // Room for the last card's hard shadow at the viewport edge.
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final browseNote = results[index];
        final selected =
            selectionMode && selectedCardIds.contains(browseNote.cardId);
        return NoteCard(
          browseNote: browseNote,
          optionCount: optionCount,
          selected: selected,
          onTap: selectionMode ? () => onToggleSelect(browseNote) : null,
          onLongPress:
              selectionMode ? null : () => onEnterSelectMode(browseNote),
          trailing: selectionMode
              ? Icon(
                  selected ? Icons.check_box : Icons.check_box_outline_blank,
                  color: scheme.onSurface,
                )
              : BrowseRowMenu(
                  browseNote: browseNote,
                  onSelected: (action) => onRowAction(action, browseNote),
                ),
        );
      },
    );
  }
}
