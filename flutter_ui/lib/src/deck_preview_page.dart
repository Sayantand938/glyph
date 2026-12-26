import 'dart:convert';
import 'dart:io';

import 'package:dart_engine/dart_engine.dart';
import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'database_provider.dart';
import 'add_note_page.dart';
import 'study_page.dart';
import 'browse_page.dart';
import 'widgets/app_icon.dart';
import 'widgets/skeletons.dart';

/// Deck preview page — deck info screen with stats, actions, and charts.
/// Layout: stat cards → action buttons → charts (state donut, reviews bar, due forecast).
/// Kebab menu: rename, export JSON, import JSON (dedupe + FSRS + logs), delete.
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

  // ---- Delete ----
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

  // ---- Export: save notes + FSRS + review logs as JSON ----
  Future<void> _handleExport() async {
    try {
      final db = await DatabaseProvider.instance;
      final notes = await db.getNotesForDeck(deck.id);
      final logs = await db.getReviewLogsForDeck(deck.id);

      final exportData = {
        'deck': deck.name,
        'version': 2,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'notes': notes.map((n) => {
          'id': n.id,
          'question': n.question,
          'option1': n.option1,
          'option2': n.option2,
          'option3': n.option3,
          'option4': n.option4,
          'answer': n.answer,
          'explanation': n.explanation,
          'tags': n.tags,
          'fsrsState': n.fsrsState,
          'fsrsStep': n.fsrsStep,
          'fsrsStability': n.fsrsStability,
          'fsrsDifficulty': n.fsrsDifficulty,
          'fsrsDue': n.fsrsDue.toIso8601String(),
          'fsrsLastReview': n.fsrsLastReview?.toIso8601String(),
        }).toList(),
        'reviewLogs': logs.map((log) => {
          'noteId': log.noteId,
          'rating': log.rating,
          'reviewedAt': log.reviewedAt.toIso8601String(),
          'reviewDurationMs': log.reviewDurationMs,
          'stateBefore': log.stateBefore,
          'stateAfter': log.stateAfter,
        }).toList(),
      };

      final jsonStr = const JsonEncoder.withIndent('  ').convert(exportData);
      final fileName = '${deck.name.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_').toLowerCase()}.json';

      final location = await getSaveLocation(
        suggestedName: fileName,
        acceptedTypeGroups: [
          XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
      );
      if (location == null) return; // User cancelled

      await File(location.path).writeAsString(jsonStr);
      if (mounted) {
        setState(() {
          _importResult = 'Exported ${notes.length} notes · ${logs.length} logs';
          _importError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _importResult = 'Export failed: $e';
          _importError = true;
        });
      }
    }
  }

  // ---- Import: read JSON, dedupe, remap IDs, restore FSRS + logs ----
  Future<void> _handleImport() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
      );
      if (file == null) return; // User cancelled

      final text = await file.readAsString();
      final data = jsonDecode(text) as Map<String, dynamic>;

      final notes = (data['notes'] as List<dynamic>?) ?? [];
      final reviewLogs = (data['reviewLogs'] as List<dynamic>?) ?? [];
      final isV2 = (data['version'] as int? ?? 1) >= 2;

      final db = await DatabaseProvider.instance;
      final existing = await db.getNotesForDeck(deck.id);
      final existingByQuestion = <String, Note>{
        for (final n in existing) n.question.trim().toLowerCase(): n,
      };

      // Pass 1: Import notes, build { originalId → newId } map
      final idMap = <int, int>{};
      var imported = 0, skipped = 0, failed = 0;

      for (final raw in notes) {
        final note = raw as Map<String, dynamic>;
        final question = note['question'] as String?;
        final option1 = note['option1'] as String?;
        final option2 = note['option2'] as String?;
        final option3 = note['option3'] as String?;
        final option4 = note['option4'] as String?;
        final answer = note['answer'] as int?;

        if (question == null || option1 == null || option2 == null ||
            option3 == null || option4 == null || answer == null ||
            answer < 1 || answer > 4) {
          failed++;
          continue;
        }

        final key = question.trim().toLowerCase();
        final originalId = note['id'] as int?;

        if (existingByQuestion.containsKey(key)) {
          final existingNote = existingByQuestion[key]!;
          if (originalId != null) idMap[originalId] = existingNote.id;
          skipped++;
          continue;
        }

        try {
          final newId = await db.createNote(
            deck.id,
            question: question,
            option1: option1,
            option2: option2,
            option3: option3,
            option4: option4,
            answer: answer,
            explanation: note['explanation'] as String?,
            tags: note['tags'] as String?,
          );
          if (originalId != null) idMap[originalId] = newId;
          imported++;
        } catch (_) {
          failed++;
        }
      }

      // Pass 2: Restore FSRS state (v2 only)
      var fsrsRestored = 0;
      if (isV2) {
        for (final raw in notes) {
          final note = raw as Map<String, dynamic>;
          final originalId = note['id'] as int?;
          if (originalId == null) continue;
          final newId = idMap[originalId];
          if (newId == null) continue;
          if (note['fsrsLastReview'] == null) continue;

          try {
            await db.restoreNoteFsrsState(
              newId,
              fsrsState: note['fsrsState'] as int? ?? 1,
              fsrsStep: note['fsrsStep'] as int?,
              fsrsStability: (note['fsrsStability'] as num?)?.toDouble(),
              fsrsDifficulty: (note['fsrsDifficulty'] as num?)?.toDouble(),
              fsrsDue: DateTime.parse(note['fsrsDue'] as String),
              fsrsLastReview: note['fsrsLastReview'] != null
                  ? DateTime.parse(note['fsrsLastReview'] as String)
                  : null,
            );
            fsrsRestored++;
          } catch (_) {}
        }
      }

      // Pass 3: Import review logs with remapped note IDs
      var logsImported = 0;
      for (final raw in reviewLogs) {
        final log = raw as Map<String, dynamic>;
        final originalNoteId = log['noteId'] as int?;
        if (originalNoteId == null) continue;
        final newNoteId = idMap[originalNoteId];
        if (newNoteId == null) continue;

        try {
          await db.insertReviewLog(
            noteId: newNoteId,
            rating: log['rating'] as int,
            reviewedAt: DateTime.parse(log['reviewedAt'] as String),
            reviewDurationMs: log['reviewDurationMs'] as int?,
            stateBefore: log['stateBefore'] as int,
            stateAfter: log['stateAfter'] as int,
          );
          logsImported++;
        } catch (_) {}
      }

      if (mounted) {
        setState(() {
          final parts = [
            'Imported $imported',
            'Skipped $skipped (dup)',
            if (failed > 0) 'Failed $failed',
            if (fsrsRestored > 0) 'FSRS $fsrsRestored',
            if (logsImported > 0) 'Logs $logsImported',
          ];
          _importResult = parts.join(' · ');
          _importError = false;
        });
        _loadStats();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _importResult = 'Import failed: $e';
          _importError = true;
        });
      }
    }
  }

  void _openStudy() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => StudyPage(deck: deck)),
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
                  _buildHeader(context),
                  if (_importResult != null) _buildImportBanner(),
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
                                _buildStatCards(),
                                const SizedBox(height: 24),
                                _buildActionButtons(),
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

  Widget _buildImportBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _importError
            ? AppColors.red950.withValues(alpha: 0.5)
            : AppColors.emerald950.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _importError ? AppColors.red600 : AppColors.emerald600,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _importResult!,
              style: AppText.body.copyWith(
                fontSize: 13,
                color: _importError ? AppColors.red500 : AppColors.emerald500,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _importResult = null),
            child: Text(
              '✕',
              style: TextStyle(
                color: _importError ? AppColors.red500 : AppColors.emerald500,
                fontSize: 14,
              ),
            ),
          ),
        ],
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
          Expanded(
            child: Text(
              deck.name,
              style: AppText.brand,
              overflow: TextOverflow.ellipsis,
            ),
          ),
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
              if (value == 'export') _handleExport();
              if (value == 'import') _handleImport();
              if (value == 'delete') _handleDelete(context);
            },
            itemBuilder: (ctx) => [
              _menuItem('rename', AppIconName.pencil, 'Rename deck', AppColors.zinc400),
              _menuItem('export', AppIconName.download, 'Export JSON', AppColors.zinc400),
              _menuItem('import', AppIconName.upload, 'Import JSON', AppColors.zinc400),
              const PopupMenuDivider(),
              _menuItem('delete', AppIconName.trash, 'Delete deck', AppColors.red600),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    AppIconName icon,
    String label,
    Color color,
  ) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          AppIcon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Text(
            label,
            style: AppText.body.copyWith(
              color: value == 'delete' ? AppColors.red600 : AppColors.zinc400,
            ),
          ),
        ],
      ),
    );
  }

  // ---- Stat cards ----
  Widget _buildStatCards() {
    final s = _stats;
    if (s == null) return const SizedBox.shrink();

    final cards = [
      ('Total', s.total, AppColors.zinc400, AppColors.zinc800),
      ('New', s.newCount, AppColors.blue500, AppColors.blue500),
      ('Learning', s.learningCount, AppColors.amber400, AppColors.amber500),
      ('Due', s.dueCount, AppColors.emerald500, AppColors.emerald500),
      ('Mature', s.reviewCount, AppColors.zinc400, AppColors.zinc800),
    ];

    return Row(
      children: cards.map((c) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.zinc900.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: c.$4.withValues(alpha: c.$4 == AppColors.zinc800 ? 1.0 : 0.3),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    '${c.$2}',
                    style: AppText.body.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: c.$3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    c.$1.toUpperCase(),
                    style: AppText.bodyFaint.copyWith(
                      fontSize: 10,
                      letterSpacing: 1.0,
                      color: AppColors.zinc500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ---- Action buttons ----
  Widget _buildActionButtons() {
    final s = _stats;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                label: 'Study New',
                sublabel: '${s?.newCount ?? 0}',
                icon: AppIconName.zap,
                color: AppColors.blue600,
                hoverColor: AppColors.blue500,
                onTap: _openStudy,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionButton(
                label: 'Study Due',
                sublabel: '${s?.dueCount ?? 0}',
                icon: AppIconName.clock,
                color: AppColors.emerald600,
                hoverColor: AppColors.emerald500,
                onTap: _openStudy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                label: 'Browse',
                icon: AppIconName.list,
                color: AppColors.zinc800,
                hoverColor: AppColors.zinc700,
                textColor: AppColors.zinc400,
                onTap: _openBrowse,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionButton(
                label: 'Add Note',
                icon: AppIconName.plus,
                color: AppColors.zinc800,
                hoverColor: AppColors.zinc700,
                textColor: AppColors.zinc400,
                onTap: _openAddNote,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---- Charts ----
  Widget _buildCharts() {
    final s = _stats!;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _StateDonut(stats: s)),
            const SizedBox(width: 16),
            Expanded(child: _PerformancePanel(stats: s)),
          ],
        ),
        const SizedBox(height: 16),
        _ReviewsBarChart(data: s.reviewsPerDay),
        const SizedBox(height: 16),
        _DueForecastChart(data: s.dueForecast),
      ],
    );
  }
}

// ---- Action button widget ----

class _ActionButton extends StatelessWidget {
  final String label;
  final String? sublabel;
  final AppIconName icon;
  final Color color;
  final Color hoverColor;
  final Color? textColor;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.hoverColor,
    required this.onTap,
    this.sublabel,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final fg = textColor ?? AppColors.white;
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        foregroundColor: fg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      ).copyWith(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) return hoverColor;
          return color;
        }),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIcon(icon, size: 16, color: fg),
          const SizedBox(width: 8),
          Text(label, style: AppText.body.copyWith(fontWeight: FontWeight.w500)),
          if (sublabel != null) ...[
            const SizedBox(width: 6),
            Text(
              sublabel!,
              style: AppText.bodyFaint.copyWith(fontSize: 12, color: fg.withValues(alpha: 0.7)),
            ),
          ],
        ],
      ),
    );
  }
}

// ---- State donut chart ----

class _StateDonut extends StatelessWidget {
  final DeckDetailedStats stats;

  const _StateDonut({required this.stats});

  @override
  Widget build(BuildContext context) {
    final total = stats.total > 0 ? stats.total : 1;
    final segments = [
      ('New', stats.newCount, AppColors.blue500),
      ('Learning', stats.learningCount, AppColors.amber400),
      ('Mature', stats.reviewCount, AppColors.emerald500),
    ].where((s) => s.$2 > 0).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.zinc900.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.zinc800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CARD STATES',
            style: AppText.bodyFaint.copyWith(
              fontSize: 12,
              letterSpacing: 1.2,
              color: AppColors.zinc500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: CustomPaint(
                  painter: _DonutPainter(
                    segments: segments
                        .map((s) => (s.$2 / total, s.$3))
                        .toList(),
                    total: stats.total,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: segments.map((s) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: s.$3,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${s.$1} ',
                            style: AppText.bodyFaint.copyWith(fontSize: 12),
                          ),
                          Text(
                            '${s.$2}',
                            style: AppText.body.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.zinc400,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<(double, Color)> segments;
  final int total;

  _DonutPainter({required this.segments, required this.total});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    final strokeWidth = 12.0;

    // Background ring
    final bgPaint = Paint()
      ..color = AppColors.zinc800
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    // Segments
    var startAngle = -3.14159265358979 / 2; // Start at top
    for (final (fraction, color) in segments) {
      final sweepAngle = fraction * 2 * 3.14159265358979;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }

    // Center total
    final textPainter = TextPainter(
      text: TextSpan(
        text: '$total',
        style: AppText.body.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ---- Performance panel ----

class _PerformancePanel extends StatelessWidget {
  final DeckDetailedStats stats;

  const _PerformancePanel({required this.stats});

  @override
  Widget build(BuildContext context) {
    final rate = stats.retentionRate;
    final rateColor = rate >= 80
        ? AppColors.emerald500
        : rate >= 60
            ? AppColors.amber400
            : AppColors.red500;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.zinc900.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.zinc800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PERFORMANCE',
            style: AppText.bodyFaint.copyWith(
              fontSize: 12,
              letterSpacing: 1.2,
              color: AppColors.zinc500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Retention', style: AppText.bodyFaint.copyWith(fontSize: 12)),
              Text(
                '${rate.toStringAsFixed(0)}%',
                style: AppText.body.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: rateColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (rate / 100).clamp(0.0, 1.0),
              backgroundColor: AppColors.zinc800,
              valueColor: AlwaysStoppedAnimation(rateColor),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total reviews', style: AppText.bodyFaint.copyWith(fontSize: 12)),
              Text(
                '${stats.totalReviews}',
                style: AppText.body.copyWith(fontSize: 14, color: AppColors.zinc400),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Avg stability', style: AppText.bodyFaint.copyWith(fontSize: 12)),
              Text(
                '${stats.avgStability.toStringAsFixed(1)}d',
                style: AppText.body.copyWith(fontSize: 14, color: AppColors.zinc400),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---- Reviews bar chart ----

class _ReviewsBarChart extends StatelessWidget {
  final Map<String, int> data;

  const _ReviewsBarChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.toList();
    final last14 = entries.length > 14
        ? entries.sublist(entries.length - 14)
        : entries;
    final max = last14.map((e) => e.value).fold(0, (a, b) => a > b ? a : b);
    final maxVal = max > 0 ? max : 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.zinc900.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.zinc800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'REVIEWS · LAST 14 DAYS',
            style: AppText.bodyFaint.copyWith(
              fontSize: 12,
              letterSpacing: 1.2,
              color: AppColors.zinc500,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: last14.map((e) {
                final day = e.key.substring(8);
                final height = maxVal > 0 ? (e.value / maxVal) * 72.0 : 2.0;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: height.clamp(2.0, 72.0),
                          decoration: BoxDecoration(
                            color: AppColors.blue500.withValues(alpha: 0.7),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          day,
                          style: AppText.bodyFaint.copyWith(
                            fontSize: 9,
                            color: AppColors.zinc600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ---- Due forecast chart ----

class _DueForecastChart extends StatelessWidget {
  final Map<String, int> data;

  const _DueForecastChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.toList();
    final max = entries.map((e) => e.value).fold(0, (a, b) => a > b ? a : b);
    final maxVal = max > 0 ? max : 1;
    const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.zinc900.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.zinc800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DUE FORECAST · NEXT 7 DAYS',
            style: AppText.bodyFaint.copyWith(
              fontSize: 12,
              letterSpacing: 1.2,
              color: AppColors.zinc500,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: entries.asMap().entries.map((entry) {
                final idx = entry.key;
                final e = entry.value;
                final d = DateTime.parse('${e.key}T00:00:00');
                final dayLabel = dayNames[d.weekday % 7];
                final height = maxVal > 0 ? (e.value / maxVal) * 56.0 : 2.0;
                final isToday = idx == 0;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (e.value > 0)
                          Text(
                            '${e.value}',
                            style: AppText.bodyFaint.copyWith(
                              fontSize: 10,
                              color: AppColors.zinc400,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        const SizedBox(height: 2),
                        Container(
                          height: height.clamp(2.0, 56.0),
                          decoration: BoxDecoration(
                            color: isToday
                                ? AppColors.emerald500.withValues(alpha: 0.8)
                                : AppColors.emerald500.withValues(alpha: 0.4),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dayLabel,
                          style: AppText.bodyFaint.copyWith(
                            fontSize: 9,
                            color: isToday ? AppColors.emerald500 : AppColors.zinc600,
                            fontWeight: isToday ? FontWeight.w500 : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
