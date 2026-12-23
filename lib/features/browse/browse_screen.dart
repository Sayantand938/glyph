import 'dart:async';

import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/flag_badge.dart';
import '../../shared/widgets/grid_background.dart';
import '../../ui/components/app_icon_button.dart';
import '../../ui/tokens.dart';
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
/// actions: edit, delete, suspend/unsuspend and flags. A Select mode
/// enables bulk suspend/unsuspend across cards.
///
/// Search is served by [GlyphBackend.searchNotes]: every token of the
/// query must match the note's fields or deck name. Keystrokes are
/// debounced and stale in-flight responses are discarded. Tag and flag
/// filters narrow the result set server-side.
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
  List<TagInfo> _tags = [];
  bool _loading = true;
  String? _error;

  String? _tagFilter;
  CardFlag? _flagFilter;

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
    unawaited(_loadTags());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.removeListener(_onQueryChanged);
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  Future<void> _loadTags() async {
    try {
      final list = await widget.backend.listTags();
      if (!mounted) return;
      setState(() => _tags = list.items);
    } on ApiFailure {
      // Tag filters degrade gracefully — search still works.
    }
  }

  Future<void> _load() async {
    // Discard responses that arrive out of order — only the latest
    // query's result may reach the UI.
    final seq = ++_requestSeq;
    try {
      final list = await widget.backend.searchNotes(
        _search.text,
        tag: _tagFilter,
        flag: _flagFilter,
      );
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
      await _loadTags();
    }
  }

  /// Delete after explicit confirmation, then reload — tag counts
  /// change too, so the tag list reloads as well.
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
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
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
    await _loadTags();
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
                                icon: Icons.arrow_back,
                                tooltip: 'Back',
                                onTap: () => Navigator.of(context).pop(),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  'Browse',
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
                            ],
                          ),
                          SizedBox(height: isWide ? 28 : 20),
                          _searchField(scheme),
                          const SizedBox(height: 12),
                          _filterBar(scheme, textTheme),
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
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        boxShadow: hardShadow(scheme),
      ),
      child: TextField(
        controller: _search,
        decoration: InputDecoration(
          hintText: 'Search notes, decks, tags',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  onPressed: _search.clear,
                  icon: const Icon(Icons.close),
                  tooltip: 'Clear',
                ),
        ),
        style: TextStyle(color: scheme.onSurface),
      ),
    );
  }

  /// Tag + flag filter dropdowns and the Select-mode toggle.
  Widget _filterBar(ColorScheme scheme, TextTheme textTheme) {
    return Row(
      children: [
        Expanded(child: _tagDropdown(scheme, textTheme)),
        const SizedBox(width: 12),
        Expanded(child: _flagDropdown(scheme, textTheme)),
        const SizedBox(width: 12),
        if (_selectionMode)
          TextButton(
            onPressed: () => setState(() {
              _selectionMode = false;
              _selectedCardIds.clear();
            }),
            style: TextButton.styleFrom(foregroundColor: scheme.onSurface),
            child: const Text('Done'),
          )
        else
          TextButton.icon(
            onPressed: _results.isEmpty
                ? null
                : () => setState(() => _selectionMode = true),
            icon: const Icon(Icons.check_box_outlined, size: 18),
            label: const Text('Select'),
            style: TextButton.styleFrom(foregroundColor: scheme.onSurface),
          ),
      ],
    );
  }

  Widget _tagDropdown(ColorScheme scheme, TextTheme textTheme) {
    return _dropdownFrame(
      scheme,
      child: DropdownButton<String?>(
        value: _tagFilter,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        icon: const Icon(Icons.arrow_drop_down),
        style: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
        dropdownColor: scheme.surfaceContainer,
        items: [
          const DropdownMenuItem<String?>(value: null, child: Text('All tags')),
          for (final tag in _tags)
            DropdownMenuItem<String?>(
              value: tag.name,
              child: Text(
                '${tag.name} (${tag.noteCount})',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (value) {
          setState(() => _tagFilter = value);
          _load();
        },
      ),
    );
  }

  Widget _flagDropdown(ColorScheme scheme, TextTheme textTheme) {
    return _dropdownFrame(
      scheme,
      child: DropdownButton<CardFlag?>(
        value: _flagFilter,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        icon: const Icon(Icons.arrow_drop_down),
        style: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
        dropdownColor: scheme.surfaceContainer,
        items: [
          const DropdownMenuItem<CardFlag?>(
            value: null,
            child: Text('All flags'),
          ),
          for (final flag in CardFlag.values)
            DropdownMenuItem<CardFlag?>(
              value: flag,
              child: Text('Flag: ${flagLabel(flag)}'),
            ),
        ],
        onChanged: (value) {
          setState(() => _flagFilter = value);
          _load();
        },
      ),
    );
  }

  Widget _dropdownFrame(ColorScheme scheme, {required Widget child}) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.centerLeft,
      child: child,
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
      final filtered =
          query.isNotEmpty || _tagFilter != null || _flagFilter != null;
      return EmptyState(
        icon: Icons.search_off_outlined,
        title: filtered ? 'No results' : 'No notes yet',
        subtitle: filtered
            ? 'No notes match the current search and filters.'
            : 'Notes you add to any deck will show up here.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_selectionMode) _selectionBar(scheme, textTheme),
        Expanded(child: _resultList(scheme)),
      ],
    );
  }

  /// Bulk-action bar shown in Select mode.
  Widget _selectionBar(ColorScheme scheme, TextTheme textTheme) {
    final count = _selectedCardIds.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(
            '$count selected',
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: count == 0 ? null : () => _setSelectedSuspended(true),
            style: TextButton.styleFrom(foregroundColor: scheme.onSurface),
            child: const Text('Suspend'),
          ),
          TextButton(
            onPressed: count == 0 ? null : () => _setSelectedSuspended(false),
            style: TextButton.styleFrom(foregroundColor: scheme.onSurface),
            child: const Text('Unsuspend'),
          ),
        ],
      ),
    );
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
          selected: selected,
          onTap: _selectionMode ? () => _toggleSelect(browseNote) : null,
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
        const PopupMenuItem(value: 'edit', child: Text('Edit')),
        const PopupMenuItem(value: 'delete', child: Text('Delete')),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'toggle_suspend',
          child: Text(browseNote.suspended ? 'Unsuspend' : 'Suspend'),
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
