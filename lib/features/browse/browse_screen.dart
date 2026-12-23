import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/widgets.dart';
import '../../ui/ui.dart';
import '../notes/note_editor_screen.dart';
import 'browse_search_controller.dart';
import 'widgets/widgets.dart';

/// Browse screen — search every note across every deck.
///
/// Results render as full note cards with a kebab menu (edit, delete,
/// suspend/unsuspend, flags). Long-press enters select mode for bulk
/// actions. Search sends a DSL query string to the backend, which
/// parses and executes it behind the contract — the frontend never
/// filters datasets itself.
///
/// The search lifecycle lives in [BrowseSearchController]; header,
/// search bar, content list, row menu, and bulk menu live in
/// [widgets/].
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({
    super.key,
    required this.backend,
    this.initialQuery = '',
  });

  final GlyphBackend backend;

  /// Presets the search field (e.g. a deck name from deck info).
  final String initialQuery;

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late final BrowseSearchController _searchController;
  List<BrowseNote> _results = [];
  bool _loading = true;
  String? _error;

  bool _selectionMode = false;
  final Set<int> _selectedCardIds = {};

  @override
  void initState() {
    super.initState();
    _searchController = BrowseSearchController(
      backend: widget.backend,
      initialQuery: widget.initialQuery,
      onResults: (items) {
        if (!mounted) return;
        setState(() {
          _results = items;
          _loading = false;
          _error = null;
          // Drop selected cards that left the result set.
          _selectedCardIds.removeWhere(
            (id) => _results.every((b) => b.cardId != id),
          );
        });
      },
      onError: (message) {
        if (!mounted) return;
        setState(() {
          _error = message;
          _loading = false;
        });
      },
    );
    _searchController.load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  TextEditingController get _search => _searchController.search;

  void _onQueryChanged() {
    // Rebuild so the clear button appears/disappears with text.
    setState(() {});
    _searchController.onQueryChanged();
  }

  void _toggleSelect(BrowseNote browseNote) {
    setState(() {
      final id = browseNote.cardId;
      if (_selectedCardIds.contains(id)) {
        _selectedCardIds.remove(id);
      } else {
        _selectedCardIds.add(id);
      }
    });
  }

  /// Long-press entry into select mode: the pressed card starts out
  /// checked, and the header switches to the bulk-actions chrome.
  void _enterSelectMode(BrowseNote browseNote) {
    setState(() {
      _selectionMode = true;
      _selectedCardIds.add(browseNote.cardId);
    });
  }

  void _exitSelectMode() {
    setState(() {
      _selectionMode = false;
      _selectedCardIds.clear();
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs a backend action, surfacing ApiFailure as a snackbar.
  /// Returns false if the action failed.
  Future<bool> _runAction(Future<void> Function() action) async {
    try {
      await action();
    } on ApiFailure catch (f) {
      if (mounted) _snack(f.message);
      return false;
    }
    return true;
  }

  Future<void> _reload() => _searchController.load();

  /// Opens the editor in edit mode; a saved note reloads the list and
  /// confirms through a snackbar.
  Future<void> _openEdit(BrowseNote browseNote) async {
    final updated = await Navigator.of(context).push<Note>(
      MaterialPageRoute<Note>(
        builder: (_) => NoteEditorScreen(
          backend: widget.backend,
          deckId: browseNote.note.deckId,
          note: browseNote.note,
        ),
      ),
    );
    if (updated != null && mounted) {
      _snack('Note updated');
      await _reload();
    }
  }

  /// Delete after explicit confirmation, then reload.
  Future<void> _deleteNote(BrowseNote browseNote) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppConfirmDialog(
        title: 'Delete note?',
        message: '"${browseNote.note.question}" and its card and review '
            'history will be permanently deleted.',
        confirmLabel: 'Delete',
      ),
    );
    if (confirmed != true) return;
    final ok = await _runAction(
      () => widget.backend.deleteNote(browseNote.note.id),
    );
    if (!ok || !mounted) return;
    _snack('Note deleted');
    await _reload();
  }

  Future<void> _onRowAction(String action, BrowseNote browseNote) async {
    switch (action) {
      case 'edit':
        await _openEdit(browseNote);
        return;
      case 'delete':
        await _deleteNote(browseNote);
        return;
      case 'toggle_suspend':
        await widget.backend.setCardSuspended(
          browseNote.cardId,
          !browseNote.suspended,
        );
      default:
        if (action.startsWith('flag_')) {
          final name = action.substring('flag_'.length);
          await widget.backend.setCardFlag(
            browseNote.cardId,
            CardFlag.values.asNameMap()[name] ?? CardFlag.none,
          );
        }
    }
    if (mounted) await _reload();
  }

  Future<void> _onBulkAction(String action) async {
    switch (action) {
      case 'suspend':
        await _setSelectedSuspended(true);
      case 'unsuspend':
        await _setSelectedSuspended(false);
      case 'delete':
        await _bulkDelete();
      default:
        if (action.startsWith('flag_')) {
          final name = action.substring('flag_'.length);
          await _bulkSetFlag(
            CardFlag.values.asNameMap()[name] ?? CardFlag.none,
          );
        }
    }
  }

  Future<void> _setSelectedSuspended(bool suspended) async {
    final ids = [..._selectedCardIds];
    for (final id in ids) {
      await widget.backend.setCardSuspended(id, suspended);
    }
    if (!mounted) return;
    _exitSelectMode();
    _snack(
      '${ids.length} card${ids.length == 1 ? '' : 's'} '
      '${suspended ? 'suspended' : 'unsuspended'}',
    );
    await _reload();
  }

  /// Bulk-delete all selected notes after explicit confirmation.
  Future<void> _bulkDelete() async {
    final count = _selectedCardIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppConfirmDialog(
        title: 'Delete selected?',
        message: '$count note${count == 1 ? '' : 's'} and their cards, '
            'review history will be permanently deleted.',
        confirmLabel: 'Delete',
      ),
    );
    if (confirmed != true) return;
    for (final cardId in [..._selectedCardIds]) {
      final note = _results.firstWhere((b) => b.cardId == cardId);
      final ok = await _runAction(
        () => widget.backend.deleteNote(note.note.id),
      );
      if (!ok) return;
    }
    if (!mounted) return;
    _exitSelectMode();
    _snack('$count note${count == 1 ? '' : 's'} deleted');
    await _reload();
  }

  /// Bulk-set flag on all selected cards.
  Future<void> _bulkSetFlag(CardFlag flag) async {
    final ids = [..._selectedCardIds];
    for (final id in ids) {
      await widget.backend.setCardFlag(id, flag);
    }
    if (!mounted) return;
    _exitSelectMode();
    _snack(
      '${ids.length} card${ids.length == 1 ? '' : 's'} flagged '
      '${flagLabel(flag)}',
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return AppPageShell(
      builder: (context, isWide) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BrowseHeader(
            isWide: isWide,
            selectionMode: _selectionMode,
            selectedCount: _selectedCardIds.length,
            onBack: () => Navigator.of(context).pop(),
            onExitSelectMode: _exitSelectMode,
            onBulkAction: _onBulkAction,
          ),
          SizedBox(height: isWide ? 28 : 20),
          BrowseSearchBar(
            controller: _search,
            onChanged: _onQueryChanged,
            onSubmitted: _searchController.submit,
            onClear: () => _search.clear(),
          ),
          SizedBox(height: isWide ? 16 : 12),
          Expanded(
            child: BrowseContent(
              results: _results,
              loading: _loading,
              error: _error,
              query: _search.text,
              optionCount: widget.backend.limits.answerOptionCount,
              selectionMode: _selectionMode,
              selectedCardIds: _selectedCardIds,
              onRetry: _reload,
              onToggleSelect: _toggleSelect,
              onEnterSelectMode: _enterSelectMode,
              onRowAction: _onRowAction,
            ),
          ),
        ],
      ),
    );
  }
}
