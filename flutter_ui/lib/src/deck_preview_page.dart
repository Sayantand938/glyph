import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'database_provider.dart';
import 'add_note_page.dart';
import 'study_page.dart';
import 'browse_page.dart';
import 'widgets/skeletons.dart';
import 'deck_preview/deck_import_export.dart';
import 'deck_preview/deck_preview_header.dart';
import 'deck_preview/deck_stat_cards.dart';
import 'deck_preview/deck_action_buttons.dart';
import 'deck_preview/deck_import_banner.dart';
import 'deck_preview/charts/state_donut.dart';
import 'deck_preview/charts/performance_panel.dart';
import 'deck_preview/charts/bar_charts.dart';

/// Deck preview page — deck info screen with stats, actions, and charts.
/// Layout: stat cards → action buttons → charts (state donut, reviews bar, due forecast).
/// Mirrors React's DeckPreview.jsx.
class DeckPreviewPage extends StatefulWidget {
  final Deck deck;

  const DeckPreviewPage({super.key, required this.deck});

  @override
  State<DeckPreviewPage> createState() => _DeckPreviewPageState();
}

class _DeckPreviewPageState extends State<DeckPreviewPage> {
  DeckDetailedStats? _stats;
  bool _loading = true;
  String? _importResult;
  bool _importError = false;

  Deck get deck => widget.deck;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _loading = true);
    final db = await DatabaseProvider.instance;
    final stats = await db.getDeckDetailedStats(deck.id);
    if (mounted) {
      setState(() {
        _stats = stats;
        _loading = false;
      });
    }
  }

  // ---- Rename ----
  Future<void> _handleRename() async {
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
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('SAVE'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && newName != deck.name) {
      final db = await DatabaseProvider.instance;
      await db.updateDeck(deck.id, newName);
      if (mounted) Navigator.of(context).pop();
    }
  }

  // ---- Delete ----
  Future<void> _handleDelete() async {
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
      await db.deleteDeck(deck.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  // ---- Export / Import ----
  Future<void> _handleExport() async {
    final result = await exportDeckToJson(deck);
    if (result.message.isEmpty) return; // cancelled
    if (mounted) {
      setState(() {
        _importResult = result.message;
        _importError = result.isError;
      });
    }
  }

  Future<void> _handleImport() async {
    final result = await importDeckFromJson(deck);
    if (result.message.isEmpty) return; // cancelled
    if (mounted) {
      setState(() {
        _importResult = result.message;
        _importError = result.isError;
      });
      _loadStats();
    }
  }

  // ---- Navigation ----
  void _openStudy(String filter) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudyPage(deck: deck, filter: filter),
      ),
    ).then((_) => _loadStats());
  }

  void _openBrowse() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BrowsePage(deck: deck)),
    ).then((_) => _loadStats());
  }

  void _openAddNote() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AddNotePage(deck: deck)),
    ).then((_) => _loadStats());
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
                  DeckPreviewHeader(
                    deckName: deck.name,
                    onBack: () => Navigator.of(context).pop(),
                    onRename: _handleRename,
                    onExport: _handleExport,
                    onImport: _handleImport,
                    onDelete: _handleDelete,
                  ),
                  if (_importResult != null)
                    DeckImportBanner(
                      message: _importResult!,
                      isError: _importError,
                      onDismiss: () => setState(() => _importResult = null),
                    ),
                  Expanded(
                    child: _loading
                        ? const SingleChildScrollView(
                            padding: EdgeInsets.only(top: 24),
                            child: Column(
                              children: [
                                StatCardsSkeleton(),
                                SizedBox(height: 24),
                                Row(
                                  children: [
                                    Expanded(child: ActionButtonSkeleton()),
                                    SizedBox(width: 12),
                                    Expanded(child: ActionButtonSkeleton()),
                                  ],
                                ),
                                SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(child: ActionButtonSkeleton()),
                                    SizedBox(width: 12),
                                    Expanded(child: ActionButtonSkeleton()),
                                  ],
                                ),
                                SizedBox(height: 24),
                                ChartSkeleton(height: 112),
                                SizedBox(height: 16),
                                ChartSkeleton(height: 96),
                              ],
                            ),
                          )
                        : SingleChildScrollView(
                            padding: const EdgeInsets.only(top: 24, bottom: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_stats != null) DeckStatCards(stats: _stats!),
                                const SizedBox(height: 24),
                                DeckActionButtons(
                                  onStudyNew: () => _openStudy('new'),
                                  onStudyDue: () => _openStudy('due'),
                                  onBrowse: _openBrowse,
                                  onAddNote: _openAddNote,
                                ),
                                const SizedBox(height: 24),
                                if (_stats != null) _buildCharts(),
                              ],
                            ),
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

  Widget _buildCharts() {
    final s = _stats!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 500;

        final donut = StateDonutChart(stats: s);
        final performance = PerformancePanel(stats: s);

        return Column(
          children: [
            if (isNarrow) ...[
              donut,
              const SizedBox(height: 16),
              performance,
            ] else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: donut),
                    const SizedBox(width: 16),
                    Expanded(child: performance),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            ReviewsBarChart(data: s.reviewsPerDay, isNarrow: isNarrow),
            const SizedBox(height: 16),
            DueForecastChart(data: s.dueForecast),
          ],
        );
      },
    );
  }
}
