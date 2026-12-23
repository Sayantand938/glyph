import 'dart:async';

import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/grid_background.dart';
import '../../ui/components/app_button.dart';
import '../../ui/components/app_card.dart';
import '../../ui/components/app_icon_button.dart';
import '../../ui/components/app_segmented_button.dart';
import '../../ui/tokens.dart';
import '../tags/tag_management_page.dart';

/// Settings screen — hosts the light/dark theme switcher, the entry
/// point to tag management (a dedicated page), and FSRS scheduling.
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

  int _reviewCount = 0;
  List<double> _fsrsWeights = [];
  bool _fsrsLoading = true;
  bool _optimizing = false;
  OptimizationResult? _lastResult;

  @override
  void initState() {
    super.initState();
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
                              AppIconButton(
                                icon: Icons.arrow_back,
                                tooltip: 'Back',
                                bordered: false,
                                onTap: () => Navigator.of(context).pop(),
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
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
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
              AppSegmentedButton<ThemeMode>(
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
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Tags entry point — the full tag library (add, rename, merge,
  /// delete, delete-unused) lives on its own page.
  Widget _tagsSection(ColorScheme scheme, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel(textTheme, scheme, 'Tags'),
        const SizedBox(height: 12),
        AppCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  TagManagementPage(backend: widget.backend),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Manage tags',
                        style: textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Add, rename, merge, delete',
                        style: textTheme.bodySmall?.copyWith(
                          color:
                              scheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: scheme.onSurface),
              ],
            ),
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
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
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
                  child: AppButton(
                    label: _optimizing ? 'Optimizing…' : 'Optimize now',
                    icon: Icons.tune,
                    primary: true,
                    onPressed: (unlocked && !_optimizing)
                        ? _optimizeFsrs
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

}
