import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'database_provider.dart';
import 'add_note_page.dart';
import 'widgets/app_icon.dart';
import 'widgets/markdown_text.dart';
import 'widgets/skeletons.dart';

/// Browse page — lists all notes in a deck with search, edit, and delete.
/// Each note card shows tags, question, options (correct highlighted),
/// explanation, and FSRS state. Navigated from DeckPreviewPage via Browse button.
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
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.red600),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final db = await DatabaseProvider.instance;
      await db.deleteNote(note.id);
    }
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
    final db = _db;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 768),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  _buildSearchBar(),
                  Expanded(
                    child: db == null
                        ? const SingleChildScrollView(
                            child: NoteListSkeleton(count: 4),
                          )
                        : StreamBuilder<List<Note>>(
                            stream: db.watchNotesForDeck(widget.deck.id),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return const SingleChildScrollView(
                                  child: NoteListSkeleton(count: 4),
                                );
                              }
                              final allNotes = snapshot.data!;
                              final notes = _filterNotes(allNotes);
                              if (notes.isEmpty) {
                                return _buildEmptyState(allNotes.isEmpty);
                              }
                              return ListView.separated(
                                padding: const EdgeInsets.only(bottom: 24),
                                itemCount: notes.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  return _NoteCard(
                                    note: notes[index],
                                    onEdit: () => _handleEditNote(notes[index]),
                                    onDelete: () =>
                                        _handleDeleteNote(notes[index]),
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.zinc800, width: 0.6),
        ),
      ),
      child: Row(
        children: [
          // Back button
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const AppIcon(AppIconName.arrowLeft, size: 20),
            style: IconButton.styleFrom(
              foregroundColor: AppColors.zinc400,
              hoverColor: AppColors.zinc800,
              highlightColor: AppColors.zinc800,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              fixedSize: const Size(44, 44),
              minimumSize: const Size(44, 44),
              maximumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
            ).copyWith(
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.hovered)) return AppColors.white;
                return AppColors.zinc400;
              }),
            ),
            tooltip: 'Back',
          ),
          const SizedBox(width: 12),
          // Title + deck name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Browse', style: AppText.brand, overflow: TextOverflow.ellipsis),
                Text(
                  widget.deck.name,
                  style: AppText.bodyDim,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Add button
          FilledButton.icon(
            onPressed: _handleAddNote,
            icon: const AppIcon(AppIconName.plus, size: 16, color: AppColors.white),
            label: const Text('Add'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.blue600,
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: TextField(
        controller: _searchController,
        style: AppText.body,
        decoration: InputDecoration(
          hintText: 'Search notes...',
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 12, right: 8),
            child: AppIcon(AppIconName.search, size: 16, color: AppColors.zinc500),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 16),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDeckEmpty) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const AppIcon(AppIconName.inbox, size: 48, color: AppColors.zinc700),
          const SizedBox(height: 12),
          Text(
            isDeckEmpty
                ? 'No notes yet. Add your first note!'
                : 'No notes match your search.',
            style: AppText.bodyDim,
          ),
        ],
      ),
    );
  }
}

/// FSRS state badge — New (blue), Learning (amber), Mature (emerald).
class _StateBadge extends StatelessWidget {
  final Note note;

  const _StateBadge({required this.note});

  @override
  Widget build(BuildContext context) {
    if (note.fsrsLastReview == null) {
      return _buildBadge('New', AppColors.blue500, AppColors.blue500);
    }
    if (note.fsrsState == 1 || note.fsrsState == 3) {
      return _buildBadge('Learning', AppColors.amber400, AppColors.amber500);
    }
    return _buildBadge('Mature', AppColors.emerald500, AppColors.emerald500);
  }

  Widget _buildBadge(String label, Color textColor, Color borderColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: borderColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: AppText.bodyFaint.copyWith(
          fontSize: 14,
          color: textColor,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final Note note;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _NoteCard({
    required this.note,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final options = [note.option1, note.option2, note.option3, note.option4];
    final tags = note.tags != null
        ? note.tags!.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList()
        : <String>[];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.zinc900.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.zinc800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: tags + state badge + kebab menu
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tags
                      .map((tag) => _TagPill(label: tag))
                      .toList(),
                ),
              ),
              const SizedBox(width: 8),
              _StateBadge(note: note),
              const SizedBox(width: 4),
              // Kebab menu
              PopupMenuButton<String>(
                icon: const AppIcon(AppIconName.kebab, size: 16, color: AppColors.zinc500),
                color: AppColors.zinc900,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: AppColors.zinc800),
                ),
                tooltip: 'Note options',
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const AppIcon(AppIconName.pencil, size: 16, color: AppColors.zinc400),
                        const SizedBox(width: 10),
                        Text('Edit', style: AppText.bodyMuted),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const AppIcon(AppIconName.trash, size: 16, color: AppColors.red600),
                        const SizedBox(width: 10),
                        Text(
                          'Delete',
                          style: AppText.body.copyWith(color: AppColors.red600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Question
          MarkdownText(
            data: note.question,
            style: AppText.body.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 8),
          // Options — vertical list, correct one highlighted
          ...List.generate(4, (i) {
            final idx = i + 1;
            final isCorrect = note.answer == idx;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isCorrect
                      ? AppColors.emerald500.withValues(alpha: 0.1)
                      : AppColors.zinc950.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isCorrect
                        ? AppColors.emerald500.withValues(alpha: 0.5)
                        : AppColors.zinc800,
                  ),
                ),
                child: Row(
                  children: [
                    // Number badge
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: isCorrect
                            ? AppColors.emerald500.withValues(alpha: 0.2)
                            : AppColors.zinc800,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Center(
                        child: Text(
                          '$idx',
                          style: AppText.bodyFaint.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isCorrect
                                ? AppColors.emerald500
                                : AppColors.zinc500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Option text
                    Expanded(
                      child: MarkdownText(
                        data: options[i],
                        style: AppText.body.copyWith(
                          fontSize: 14,
                          color: isCorrect
                              ? AppColors.emerald500
                              : AppColors.zinc400,
                          height: 1.5,
                        ),
                      ),
                    ),
                    // Correct checkmark
                    if (isCorrect)
                      const Text(
                        '✓',
                        style: TextStyle(
                          color: AppColors.emerald500,
                          fontSize: 14,
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
          // Explanation
          if (note.explanation != null && note.explanation!.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.only(top: 8),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.zinc800, width: 0.6),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EXPLANATION',
                    style: AppText.bodyFaint.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.2,
                      color: AppColors.zinc600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  MarkdownText(
                    data: note.explanation!,
                    style: AppText.body.copyWith(
                      fontSize: 14,
                      color: AppColors.zinc500,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Small tag pill displayed on note cards.
class _TagPill extends StatelessWidget {
  final String label;

  const _TagPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.zinc800.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: AppColors.zinc700.withValues(alpha: 0.5),
        ),
      ),
      child: Text(
        label,
        style: AppText.bodyFaint.copyWith(fontSize: 14, color: AppColors.zinc400),
      ),
    );
  }
}
