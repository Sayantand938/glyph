import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'database_provider.dart';
import 'add_note_page.dart';
import 'widgets/app_icon.dart';
import 'widgets/add_button.dart';
import 'widgets/skeletons.dart';
import 'browse/note_card.dart';
import 'browse/note_preview_page.dart';

/// Browse page — lists all notes in a deck with search, edit, and delete.
/// Uses watchNotesForDeck() for live updates.
/// Mirrors React's BrowsePage.jsx.
class BrowsePage extends StatefulWidget {
  final Deck deck;

  const BrowsePage({super.key, required this.deck});

  @override
  State<BrowsePage> createState() => _BrowsePageState();
}

class _BrowsePageState extends State<BrowsePage> {
  final _searchController = TextEditingController();
  String _query = '';
  GlyphDatabase? _db;

  @override
  void initState() {
    super.initState();
    _initDb();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text);
    });
  }

  Future<void> _initDb() async {
    final db = await DatabaseProvider.instance;
    if (mounted) setState(() => _db = db);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Note> _filterNotes(List<Note> notes) {
    if (_query.trim().isEmpty) return notes;
    final q = _query.toLowerCase();
    return notes.where((n) {
      return n.question.toLowerCase().contains(q) ||
          n.option1.toLowerCase().contains(q) ||
          n.option2.toLowerCase().contains(q) ||
          n.option3.toLowerCase().contains(q) ||
          n.option4.toLowerCase().contains(q) ||
          (n.tags ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _handleDeleteNote(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete note?'),
        content: Text(
          '"${note.question.length > 80 ? '${note.question.substring(0, 80)}...' : note.question}"',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final db = await DatabaseProvider.instance;
      await db.deleteNote(note.id);
    }
  }

  void _handlePreviewNote(Note note) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotePreviewPage(deck: widget.deck, note: note),
      ),
    );
  }

  void _handleEditNote(Note note) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddNotePage(deck: widget.deck, note: note),
      ),
    );
  }

  void _handleAddNote() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddNotePage(deck: widget.deck),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final db = _db;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 768),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: db == null
                  ? _buildContent(context, colors, null)
                  : StreamBuilder<List<Note>>(
                      stream: db.watchNotesForDeck(widget.deck.id),
                      builder: (context, snapshot) =>
                          _buildContent(context, colors, snapshot.data),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppThemeColors colors,
    List<Note>? allNotes,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context, colors, allNotes?.length ?? 0),
        _buildSearchBar(context, colors),
        Expanded(
          child: allNotes == null
              ? const SingleChildScrollView(
                  child: NoteListSkeleton(count: 4),
                )
              : _buildNoteList(context, colors, allNotes),
        ),
      ],
    );
  }

  Widget _buildNoteList(
    BuildContext context,
    AppThemeColors colors,
    List<Note> allNotes,
  ) {
    final notes = _filterNotes(allNotes);
    if (notes.isEmpty) {
      return _buildEmptyState(context, colors, allNotes.isEmpty);
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: notes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return BrowseNoteCard(
          note: notes[index],
          onPreview: () => _handlePreviewNote(notes[index]),
          onEdit: () => _handleEditNote(notes[index]),
          onDelete: () => _handleDeleteNote(notes[index]),
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppThemeColors colors,
    int noteCount,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.borderColor, width: colors.borderWidth),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: AppIcon(AppIconName.arrowLeft, size: 20, color: colors.textPrimary),
            style: IconButton.styleFrom(
              foregroundColor: colors.textPrimary,
              backgroundColor: colors.surfaceBg,
              hoverColor: colors.hoverFill,
              highlightColor: colors.pressedFill,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(colors.borderRadius),
                side: BorderSide(color: colors.borderColor, width: colors.borderWidth),
              ),
              fixedSize: const Size(44, 44),
              minimumSize: const Size(44, 44),
              maximumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
            ),
            tooltip: 'Back',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Browse', style: context.textBrand, overflow: TextOverflow.ellipsis),
                Text(
                  '${widget.deck.name} · $noteCount note${noteCount == 1 ? '' : 's'}',
                  style: context.textBody, // React: text-sm text-term-green
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, AppThemeColors colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      // IntrinsicHeight bounds the Row's height (scrollable ancestor
      // would otherwise let stretch force an infinite height); stretch
      // then makes the AddButton match the TextField's height.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                style: context.textBody,
                decoration: InputDecoration(
                  hintText: 'Search notes...',
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 12, right: 8),
                    child: AppIcon(AppIconName.search, size: 16, color: colors.textMuted),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 16),
                ),
              ),
            ),
            const SizedBox(width: 12),
            AddButton(
              onPressed: _handleAddNote,
              tooltip: 'Add note',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, AppThemeColors colors, bool isDeckEmpty) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIcon(AppIconName.inbox, size: 48, color: colors.cardBgHover),
          const SizedBox(height: 12),
          Text(
            isDeckEmpty
                ? 'No notes yet. Add your first note!'
                : 'No notes match your search.',
            style: context.textBodyDim,
          ),
        ],
      ),
    );
  }
}
