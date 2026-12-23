import 'dart:async';

import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/grid_background.dart';
import '../../ui/tokens.dart';

/// Settings screen — hosts the light/dark theme switcher and tag
/// management (rename, merge, delete unused).
///
/// Keeps the theme selection in local state (route content does not
/// rebuild from parent props) and pushes changes up via
/// [onThemeModeChanged]. Tag data goes through the [GlyphBackend]
/// contract like every other screen.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.backend,
    required this.initialThemeMode,
    required this.onThemeModeChanged,
  });

  final GlyphBackend backend;
  final ThemeMode initialThemeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late ThemeMode _themeMode = widget.initialThemeMode;
  List<TagInfo> _tags = [];
  bool _tagsLoading = true;

  int _reviewCount = 0;
  List<double> _fsrsWeights = [];
  bool _fsrsLoading = true;
  bool _optimizing = false;
  OptimizationResult? _lastResult;

  @override
  void initState() {
    super.initState();
    unawaited(_loadTags());
    unawaited(_loadFsrs());
  }

  Future<void> _loadFsrs() async {
    try {
      final results = await Future.wait([
        widget.backend.getReviewCount(),
        widget.backend.getFsrsWeights(),
      ]);
      if (!mounted) return;
      setState(() {
        _reviewCount = results[0] as int;
        _fsrsWeights = results[1] as List<double>;
        _fsrsLoading = false;
      });
    } on ApiFailure catch (f) {
      if (!mounted) return;
      setState(() => _fsrsLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      );
    }
  }

  Future<void> _optimizeFsrs() async {
    setState(() => _optimizing = true);
    try {
      final result = await widget.backend.optimizeFsrs();
      if (!mounted) return;
      setState(() {
        _lastResult = result;
        _fsrsWeights = result.weights;
        _reviewCount = result.reviewCount;
      });
    } on ApiFailure catch (f) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      );
    } finally {
      if (mounted) setState(() => _optimizing = false);
    }
  }

  Future<void> _loadTags() async {
    try {
      final list = await widget.backend.listTags();
      if (!mounted) return;
      setState(() {
        _tags = list.items;
        _tagsLoading = false;
      });
    } on ApiFailure catch (f) {
      if (!mounted) return;
      setState(() => _tagsLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      );
    }
  }

  Future<void> _renameTag(TagInfo tag) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _TextInputDialog(
        title: 'Rename tag',
        label: 'Tag name',
        initialText: tag.name,
        confirmLabel: 'Rename',
      ),
    );
    if (name == null || name.trim() == tag.name) return;
    try {
      await widget.backend.renameTag(tag.id, name);
    } on ApiFailure catch (f) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      );
      return;
    }
    await _loadTags();
  }

  Future<void> _mergeTag(TagInfo tag) async {
    final others = _tags.where((t) => t.id != tag.id).toList();
    if (others.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No other tag to merge into')),
      );
      return;
    }
    final target = await showDialog<TagInfo>(
      context: context,
      builder: (context) => _MergeDialog(source: tag, targets: others),
    );
    if (target == null) return;
    try {
      await widget.backend.mergeTags(tag.id, target.id);
    } on ApiFailure catch (f) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      );
      return;
    }
    await _loadTags();
  }

  Future<void> _deleteUnusedTags() async {
    int deleted;
    try {
      deleted = await widget.backend.deleteUnusedTags();
    } on ApiFailure catch (f) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      );
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$deleted unused tag(s) deleted')),
    );
    await _loadTags();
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
                          // Header: back + title
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.arrow_back),
                                tooltip: 'Back',
                                color: scheme.onSurface,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Settings',
                                style:
                                    (isWide
                                            ? textTheme.headlineLarge
                                            : textTheme.headlineMedium)
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: scheme.onSurface,
                                        ),
                              ),
                            ],
                          ),
                          SizedBox(height: isWide ? 28 : 20),
                          Expanded(
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  _appearanceSection(
                                    scheme,
                                    textTheme,
                                    isWide,
                                  ),
                                  const SizedBox(height: 28),
                                  _tagsSection(scheme, textTheme),
                                  const SizedBox(height: 28),
                                  _fsrsSection(scheme, textTheme),
                                ],
                              ),
                            ),
                          ),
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

  Widget _sectionLabel(TextTheme textTheme, ColorScheme scheme, String text) {
    return Text(
      text,
      style: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface.withValues(alpha: 0.7),
      ),
    );
  }

  Widget _appearanceSection(
    ColorScheme scheme,
    TextTheme textTheme,
    bool isWide,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel(textTheme, scheme, 'Appearance'),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: scheme.outlineVariant),
            boxShadow: hardShadow(scheme),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Theme',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<ThemeMode>(
                // Segment height is driven by content intrinsics in this
                // material_ui version, so fixed-height boxes force 64px
                // total (48px content + 16px padding = 64px total).
                segments: [
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.light,
                    icon: const SizedBox(
                      height: 48,
                      child: Center(
                        child: Icon(Icons.light_mode_outlined, size: 20),
                      ),
                    ),
                    label: isWide
                        ? const SizedBox(
                            height: 48,
                            child: Center(child: Text('Light')),
                          )
                        : null,
                    tooltip: 'Light',
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.dark,
                    icon: const SizedBox(
                      height: 48,
                      child: Center(
                        child: Icon(Icons.dark_mode_outlined, size: 20),
                      ),
                    ),
                    label: isWide
                        ? const SizedBox(
                            height: 48,
                            child: Center(child: Text('Dark')),
                          )
                        : null,
                    tooltip: 'Dark',
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.system,
                    icon: const SizedBox(
                      height: 48,
                      child: Center(
                        child: Icon(
                          Icons.brightness_auto_outlined,
                          size: 20,
                        ),
                      ),
                    ),
                    label: isWide
                        ? const SizedBox(
                            height: 48,
                            child: Center(child: Text('System')),
                          )
                        : null,
                    tooltip: 'System',
                  ),
                ],
                selected: {_themeMode},
                onSelectionChanged: (selection) {
                  final mode = selection.first;
                  setState(() => _themeMode = mode);
                  widget.onThemeModeChanged(mode);
                },
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: scheme.primary,
                  selectedForegroundColor: scheme.onPrimary,
                  backgroundColor: scheme.surface,
                  foregroundColor: scheme.onSurface,
                  side: BorderSide(color: scheme.outline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tagsSection(ColorScheme scheme, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _sectionLabel(textTheme, scheme, 'Tags')),
            TextButton(
              onPressed: _tagsLoading ? null : _deleteUnusedTags,
              style: TextButton.styleFrom(
                foregroundColor: scheme.onSurface,
              ),
              child: const Text('Delete unused'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_tagsLoading)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_tags.isEmpty)
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: scheme.outlineVariant),
            ),
            padding: const EdgeInsets.all(20),
            child: Text(
              'No tags yet. Tags are created from note fields.',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: scheme.outlineVariant),
              boxShadow: hardShadow(scheme),
            ),
            child: Column(
              children: [
                for (var i = 0; i < _tags.length; i++) ...[
                  _tagRow(scheme, textTheme, _tags[i]),
                  if (i < _tags.length - 1)
                    Divider(
                      height: 1,
                      color: scheme.outlineVariant,
                    ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  /// FSRS section: review-count progress toward the optimization
/// gate, the active weights (read-only), and the Optimize now action
/// with its loss-trace result.
  Widget _fsrsSection(ColorScheme scheme, TextTheme textTheme) {
    final threshold = widget.backend.limits.fsrsOptimizationMinReviews;
    final progress = threshold == 0
        ? 1.0
        : (_reviewCount / threshold).clamp(0.0, 1.0);
    final unlocked = _reviewCount >= threshold;
    final result = _lastResult;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel(textTheme, scheme, 'FSRS scheduling'),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: scheme.outlineVariant),
            boxShadow: hardShadow(scheme),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_fsrsLoading)
                const Center(child: CircularProgressIndicator())
              else ...[
                Text(
                  '$_reviewCount / $threshold reviews',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: scheme.surface,
                  color: scheme.onSurface,
                ),
                const SizedBox(height: 8),
                Text(
                  unlocked
                      ? 'Optimization unlocked'
                      : '${threshold - _reviewCount} more reviews to unlock optimization',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface.withValues(alpha: 0.45),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Active weights (read-only)',
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  _fsrsWeights
                      .map((w) => w.toStringAsFixed(4))
                      .join(', '),
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface.withValues(alpha: 0.45),
                    fontSize: 10,
                  ),
                ),
                if (result != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Last run: loss ${result.lossBefore.toStringAsFixed(4)}'
                    ' → ${result.lossAfter.toStringAsFixed(4)}'
                    ' in ${result.iterations} iterations'
                    ' (${result.reviewCount} reviews)',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: (unlocked && !_optimizing)
                        ? _optimizeFsrs
                        : null,
                    icon: _optimizing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.tune, size: 18),
                    label: Text(
                      _optimizing ? 'Optimizing…' : 'Optimize now',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      disabledBackgroundColor: scheme.surface,
                      disabledForegroundColor:
                          scheme.onSurface.withValues(alpha: 0.38),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _tagRow(ColorScheme scheme, TextTheme textTheme, TagInfo tag) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              tag.name,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          Text(
            '${tag.noteCount} note${tag.noteCount == 1 ? '' : 's'}',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.45),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Tag actions',
            onSelected: (action) {
              switch (action) {
                case 'rename':
                  _renameTag(tag);
                case 'merge':
                  _mergeTag(tag);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'rename', child: Text('Rename')),
              const PopupMenuItem(
                value: 'merge',
                child: Text('Merge into…'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Simple single-field input dialog used for tag renaming. Owns its
/// controller so it is disposed with the dialog route, never while the
/// route is still animating out.
class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.label,
    required this.initialText,
    required this.confirmLabel,
  });

  final String title;
  final String label;
  final String initialText;
  final String confirmLabel;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      backgroundColor: scheme.surfaceContainer,
      title: Text(widget.title, style: TextStyle(color: scheme.onSurface)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: widget.label),
        style: TextStyle(color: scheme.onSurface),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: scheme.onSurface),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop(_controller.text),
          style: FilledButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Dialog picking the merge target for a tag.
class _MergeDialog extends StatelessWidget {
  const _MergeDialog({required this.source, required this.targets});

  final TagInfo source;
  final List<TagInfo> targets;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      backgroundColor: scheme.surfaceContainer,
      title: Text(
        'Merge "${source.name}" into…',
        style: TextStyle(color: scheme.onSurface),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: targets.length,
          itemBuilder: (context, index) {
            final target = targets[index];
            return ListTile(
              title: Text(
                target.name,
                style: TextStyle(color: scheme.onSurface),
              ),
              subtitle: Text(
                '${target.noteCount} note(s)',
                style: TextStyle(
                  color: scheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
              onTap: () => Navigator.of(context).pop(target),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: scheme.onSurface),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
