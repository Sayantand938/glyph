import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'database_provider.dart';
import 'add_note_page.dart';
import 'study_page.dart';
import 'browse_page.dart';
import 'widgets/app_icon.dart';

/// Deck preview page — shown when a deck row is tapped.
/// Shows deck name, study buttons with real counts, and a kebab menu (rename/delete).
/// Mirrors React's DeckPreview.jsx.
class DeckPreviewPage extends StatefulWidget {
  final Deck deck;

  const DeckPreviewPage({super.key, required this.deck});

  @override
  State<DeckPreviewPage> createState() => _DeckPreviewPageState();
}

class _DeckPreviewPageState extends State<DeckPreviewPage> {
  DeckStudyStats? _stats;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final db = await DatabaseProvider.instance;
    final stats = await db.getDeckStudyStats(widget.deck.id);
    if (mounted) setState(() => _stats = stats);
  }

  Deck get deck => widget.deck;

  Future<void> _handleRename(BuildContext context) async {
    final controller = TextEditingController(text: deck.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename deck'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Deck name...'),
          onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && newName != deck.name) {
      final db = await DatabaseProvider.instance;
      await db.updateDeck(deck.id, newName);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _handleDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete deck?'),
        content: Text(
          '"${deck.name}" and all its notes will be permanently deleted.',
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
      await db.deleteDeck(deck.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  _buildHeader(context),
                  Expanded(child: _buildBody(context)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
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
          // Deck name
          Expanded(
            child: Text(
              deck.name,
              style: AppText.brand,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Kebab menu
          PopupMenuButton<String>(
            icon: const AppIcon(AppIconName.kebab, size: 20),
            color: AppColors.zinc900,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: AppColors.zinc800),
            ),
            tooltip: 'Deck options',
            onSelected: (value) {
              if (value == 'rename') _handleRename(context);
              if (value == 'delete') _handleDelete(context);
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    const AppIcon(AppIconName.pencil, size: 16, color: AppColors.zinc400),
                    const SizedBox(width: 10),
                    Text('Rename deck', style: AppText.bodyMuted),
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
                      'Delete deck',
                      style: AppText.body.copyWith(color: AppColors.red600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openStudy(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudyPage(deck: deck),
      ),
    ).then((_) => _loadStats()); // Refresh stats when returning
  }

  Widget _buildBody(BuildContext context) {
    final stats = _stats;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 360,
            child: Row(
              children: [
                Expanded(
                  child: _StubButton(
                    label: 'Study New',
                    sublabel: '${stats?.newCount ?? 0}',
                    color: AppColors.blue600,
                    hoverColor: AppColors.blue500,
                    onTap: () => _openStudy(context),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _StubButton(
                    label: 'Study Due',
                    sublabel: '${stats?.dueCount ?? 0}',
                    color: AppColors.emerald600,
                    hoverColor: AppColors.emerald500,
                    onTap: () => _openStudy(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 360,
            child: Row(
              children: [
                Expanded(
                  child: _StubButton(
                    label: 'Study',
                    color: AppColors.zinc800,
                    hoverColor: AppColors.zinc700,
                    textColor: AppColors.zinc400,
                    onTap: () => _openStudy(context),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _StubButton(
                    label: 'Browse',
                    color: AppColors.zinc800,
                    hoverColor: AppColors.zinc700,
                    textColor: AppColors.zinc400,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BrowsePage(deck: deck),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Add Note button — navigates to full page
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AddNotePage(deck: deck),
                ),
              );
            },
            icon: const AppIcon(AppIconName.plus, size: 16, color: AppColors.white),
            label: const Text('Add Note'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.blue600,
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StubButton extends StatelessWidget {
  final String label;
  final String? sublabel;
  final Color color;
  final Color hoverColor;
  final Color? textColor;
  final VoidCallback? onTap;

  const _StubButton({
    required this.label,
    required this.color,
    required this.hoverColor,
    this.sublabel,
    this.textColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        foregroundColor: textColor ?? AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(vertical: 20),
      ).copyWith(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) return hoverColor;
          return color;
        }),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: AppText.body.copyWith(fontWeight: FontWeight.w500)),
          if (sublabel != null)
            Text(
              sublabel!,
              style: AppText.bodyFaint.copyWith(fontSize: 12),
            ),
        ],
      ),
    );
  }
}
