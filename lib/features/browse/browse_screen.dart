import 'dart:async';

import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/flag_badge.dart';
import '../../shared/widgets/grid_background.dart';
import '../../ui/components/app_button.dart';
import '../../ui/components/app_clear_button.dart';
import '../../ui/components/app_icon_button.dart';
import '../../ui/components/app_input.dart';
import '../../ui/components/app_menu_label.dart';
import '../notes/note_editor_screen.dart';
import 'widgets/note_card.dart';

/// Browse screen — search every note across every deck.
///
/// Pushed from a deck's info screen ("Browse cards"), which presets
/// the search to the deck's name via [initialQuery]; clearing the
/// field searches every deck. Each push is a fresh route, so results
/// always load current data.
///
/// Results render as full note cards below the search field — the
/// whole note (question, options with the correct one marked,
/// explanation, tags) on one card, so nothing needs a tap-through
/// preview. Each card header carries a kebab menu with the note
/// actions: edit, delete, suspend/unsuspend and flags. Long-pressing a
/// card enters select mode (with that card checked) for bulk
/// suspend/unsuspend/flag/delete; the header's back button becomes a
/// × that exits select mode.
///
/// Search sends a DSL query string to the backend, which parses and
/// executes it behind the contract (see glyph_core's
/// application/search) — the frontend never filters datasets itself.
/// Fields: `tag:`, `deck:`, `flag:`, `is:` (suspended/flagged/due/new/
/// leeched), plus free-text and quoted phrases. Operators: implicit
/// AND (space), `OR`, `NOT` / `-` prefix, parentheses. Parse errors
/// arrive as ApiFailure(400) and surface inline. The numeric FSRS
/// fields (`stability:`, `difficulty:`, `retrievability:`) parse but
/// no-op until the contract serves memory-state data.
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({
    super.key,
    required this.backend,
    this.initialQuery = '',
  });

  final GlyphBackend backend;

  /// Presets the search field — a deck's info screen passes the deck
  /// name so the list opens scoped to that deck's notes.
  final String initialQuery;

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late final TextEditingController _search;
  List<BrowseNote> _results = [];
  bool _loading = true;
  String? _error;

  bool _selectionMode = false;
  final Set<int> _selectedCardIds = {};

  Timer? _debounce;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.initialQuery);
    _search.addListener(_onQueryChanged);
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.removeListener(_onQueryChanged);
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    // Rebuild so the clear button appears/disappears with text.
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  Future<void> _load() async {
    // Discard responses that arrive out of order — only the latest
    // query's result may reach the UI.
    final seq = ++_requestSeq;

    try {
      // The query language executes behind the contract — the
      // frontend sends the string and renders what the backend
      // returns. Parse errors arrive as ApiFailure(400) and surface
      // inline through the same error path.
      final list = await widget.backend.searchNotes(_search.text);
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _results = list.items;
        _loading = false;
        _error = null;
        // Drop selected cards that left the result set.
        _selectedCardIds.removeWhere(
          (id) => _results.every((b) => b.cardId != id),
        );
      });
    } on ApiFailure catch (f) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _error = f.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _error = 'Could not search notes: $e';
        _loading = false;
      });
    }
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
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Note updated')));
      await _load();
    }
  }

  /// Delete after explicit confirmation, then reload.
  Future<void> _deleteNote(BrowseNote browseNote) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete note?'),
        content: Text(
          '"${browseNote.note.question}" and its card and review '
          'history will be permanently deleted.',
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(false),
          ),
          AppButton(
            label: 'Delete',
            primary: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.backend.deleteNote(browseNote.note.id);
    } on ApiFailure catch (f) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.message)));
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Note deleted')));
    await _load();
  }

  Future<void> _onRowAction(String action, BrowseNote browseNote) async {
    if (action == 'edit') {
      await _openEdit(browseNote);
      return;
    }
    if (action == 'delete') {
      await _deleteNote(browseNote);
      return;
    }
    if (action == 'toggle_suspend') {
      await widget.backend.setCardSuspended(
        browseNote.cardId,
        !browseNote.suspended,
      );
    } else if (action.startsWith('flag_')) {
      final name = action.substring('flag_'.length);
      await widget.backend.setCardFlag(
        browseNote.cardId,
        CardFlag.values.asNameMap()[name] ?? CardFlag.none,
      );
    }
    if (!mounted) return;
    await _load();
  }

  Future<void> _setSelectedSuspended(bool suspended) async {
    final ids = [..._selectedCardIds];
    for (final id in ids) {
      await widget.backend.setCardSuspended(id, suspended);
    }
    if (!mounted) return;
    setState(() {
      _selectedCardIds.clear();
      _selectionMode = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${ids.length} card${ids.length == 1 ? '' : 's'} '
          '${suspended ? 'suspended' : 'unsuspended'}',
        ),
      ),
    );
    await _load();
  }

  /// Bulk-delete all selected notes after explicit confirmation.
  Future<void> _bulkDelete() async {
    final count = _selectedCardIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete selected?'),
        content: Text(
          '$count note${count == 1 ? '' : 's'} and their cards, review '
          'history will be permanently deleted.',
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(false),
          ),
          AppButton(
            label: 'Delete',
            primary: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final ids = [..._selectedCardIds];
    for (final cardId in ids) {
      final note = _results.firstWhere((b) => b.cardId == cardId);
      try {
        await widget.backend.deleteNote(note.note.id);
      } on ApiFailure catch (f) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(f.message)));
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _selectedCardIds.clear();
      _selectionMode = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$count note${count == 1 ? '' : 's'} deleted')),
    );
    await _load();
  }

  /// Bulk-set flag on all selected cards.
  Future<void> _bulkSetFlag(CardFlag flag) async {
    final ids = [..._selectedCardIds];
    for (final id in ids) {
      await widget.backend.setCardFlag(id, flag);
    }
    if (!mounted) return;
    setState(() {
      _selectedCardIds.clear();
      _selectionMode = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${ids.length} card${ids.length == 1 ? '' : 's'} flagged '
          '${flagLabel(flag)}',
        ),
      ),
    );
    await _load();
  }

  /// Bulk actions popup — shown in the header when cards are selected.
  /// Replaces the old persistent selection bar: suspend, unsuspend,
  /// delete, and flag changes all live here.
  Widget _bulkActionsMenu(ColorScheme scheme) {
    final count = _selectedCardIds.length;
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      tooltip: '$count selected — bulk actions',
      onSelected: (action) {
        switch (action) {
          case 'suspend':
            _setSelectedSuspended(true);
          case 'unsuspend':
            _setSelectedSuspended(false);
          case 'delete':
            _bulkDelete();
          default:
            if (action.startsWith('flag_')) {
              final name = action.substring('flag_'.length);
              _bulkSetFlag(
                CardFlag.values.asNameMap()[name] ?? CardFlag.none,
              );
            }
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'suspend',
          child: AppMenuLabel(
            icon: Icons.pause_circle_outline,
            label: 'Suspend',
          ),
        ),
        const PopupMenuItem(
          value: 'unsuspend',
          child: AppMenuLabel(
            icon: Icons.play_circle_outline,
            label: 'Unsuspend',
          ),
        ),
        const PopupMenuDivider(),
        for (final flag in CardFlag.values)
          PopupMenuItem(
            value: 'flag_${flag.name}',
            child: Row(
              children: [
                FlagBadge(flag: flag),
                const SizedBox(width: 8),
                Text('Flag: ${flagLabel(flag)}'),
              ],
            ),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'delete',
          child: AppMenuLabel(icon: Icons.delete_outline, label: 'Delete'),
        ),
      ],
    );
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
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 32 : 20,
                        vertical: isWide ? 28 : 16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              AppIconButton(
                                icon: _selectionMode
                                    ? Icons.close
                                    : Icons.arrow_back,
                                tooltip: _selectionMode
                                    ? 'Exit select mode'
                                    : 'Back',
                                bordered: false,
                                onTap: _selectionMode
                                    ? () => setState(() {
                                        _selectionMode = false;
                                        _selectedCardIds.clear();
                                      })
                                    : () => Navigator.of(context).pop(),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  _selectionMode
                                      ? '${_selectedCardIds.length} selected'
                                      : 'Browse',
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      (isWide
                                              ? textTheme.headlineLarge
                                              : textTheme.headlineMedium)
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: scheme.onSurface,
                                          ),
                                ),
                              ),
                              if (_selectionMode &&
                                  _selectedCardIds.isNotEmpty)
                                _bulkActionsMenu(scheme),
                            ],
                          ),
                          SizedBox(height: isWide ? 28 : 20),
                          Row(
                            children: [
                              Expanded(child: _searchField(scheme)),
                            ],
                          ),
                          SizedBox(height: isWide ? 16 : 12),
                          Expanded(child: _content(scheme, textTheme)),
                        ],
                      ),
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

  Widget _searchField(ColorScheme scheme) {
    return AppInput(
      controller: _search,
      hint: 'tag:spanish is:due OR deck:French -flag:red',
      prefixIcon: Icon(Icons.search, size: 18, color: scheme.onSurface.withValues(alpha: 0.55)),
      textInputAction: TextInputAction.search,
      onSubmitted: (_) {
        // Enter on PC / the keyboard's search key on mobile runs the
        // search immediately and dismisses the keyboard.
        _debounce?.cancel();
        _load();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      suffixIcon: _search.text.isNotEmpty
          ? AppClearButton(
              onTap: () => _search.clear(),
              tooltip: 'Clear search',
              size: 24,
              iconSize: 14,
            )
          : null,
    );
  }

  Widget _content(ColorScheme scheme, TextTheme textTheme) {
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: scheme.onSurface));
    }
    if (_error != null) {
      return ErrorState(
        title: 'Could not load notes',
        message: _error!,
        onRetry: _load,
      );
    }
    if (_results.isEmpty) {
      final query = _search.text.trim();
      return EmptyState(
        icon: Icons.search_off_outlined,
        title: query.isNotEmpty ? 'No results' : 'No notes yet',
        subtitle: query.isNotEmpty
            ? 'No notes match the current query.'
            : 'Notes you add to any deck will show up here.',
      );
    }
    return _resultList(scheme);
  }

  /// The full note cards, one per result. In Select mode the whole
  /// card toggles selection and the header trailing becomes a
  /// checkbox; otherwise it carries the kebab action menu.
  Widget _resultList(ColorScheme scheme) {
    return ListView.separated(
      // Room for the last card's hard shadow at the viewport edge.
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: _results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final browseNote = _results[index];
        final selected =
            _selectionMode && _selectedCardIds.contains(browseNote.cardId);
        return NoteCard(
          browseNote: browseNote,
          optionCount: widget.backend.limits.answerOptionCount,
          selected: selected,
          onTap: _selectionMode ? () => _toggleSelect(browseNote) : null,
          onLongPress: _selectionMode
              ? null
              : () => _enterSelectMode(browseNote),
          trailing: _selectionMode
              ? Icon(
                  selected ? Icons.check_box : Icons.check_box_outline_blank,
                  color: scheme.onSurface,
                )
              : _rowMenu(browseNote),
        );
      },
    );
  }

  /// Per-card actions: edit, delete, suspend/unsuspend, set flag.
  Widget _rowMenu(BrowseNote browseNote) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      tooltip: 'Card actions',
      onSelected: (action) => _onRowAction(action, browseNote),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'edit',
          child: AppMenuLabel(icon: Icons.edit_outlined, label: 'Edit'),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: AppMenuLabel(icon: Icons.delete_outline, label: 'Delete'),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'toggle_suspend',
          child: AppMenuLabel(
            icon: browseNote.suspended
                ? Icons.play_circle_outline
                : Icons.pause_circle_outline,
            label: browseNote.suspended ? 'Unsuspend' : 'Suspend',
          ),
        ),
        const PopupMenuDivider(),
        for (final flag in CardFlag.values)
          PopupMenuItem(
            value: 'flag_${flag.name}',
            child: Row(
              children: [
                FlagBadge(flag: flag),
                const SizedBox(width: 8),
                Text('Flag: ${flagLabel(flag)}'),
                if (browseNote.flag == flag) ...[
                  const Spacer(),
                  const Icon(Icons.check, size: 16),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
