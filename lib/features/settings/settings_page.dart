import 'dart:async';

import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';
import 'widgets/widgets.dart';

/// Settings screen — hosts the light/dark theme switcher, the entry
/// point to tag management (a dedicated page), and FSRS scheduling.
///
/// Keeps the theme selection in local state (route content does not
/// rebuild from parent props) and pushes changes up via
/// [onThemeModeChanged]. Tag data goes through the [GlyphBackend]
/// contract like every other screen.
///
/// The three sections live in [widgets/]: appearance, tags, and FSRS.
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
    return AppPageShell(
      builder: (context, isWide) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(title: 'Settings', isWide: isWide),
          SizedBox(height: isWide ? 28 : 20),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SettingsAppearanceSection(
                    themeMode: _themeMode,
                    isWide: isWide,
                    onChanged: (mode) {
                      setState(() => _themeMode = mode);
                      widget.onThemeModeChanged(mode);
                    },
                  ),
                  const SizedBox(height: 28),
                  SettingsTagsSection(backend: widget.backend),
                  const SizedBox(height: 28),
                  SettingsFsrsSection(
                    reviewCount: _reviewCount,
                    fsrsWeights: _fsrsWeights,
                    loading: _fsrsLoading,
                    optimizing: _optimizing,
                    lastResult: _lastResult,
                    threshold:
                        widget.backend.limits.fsrsOptimizationMinReviews,
                    onOptimize: _optimizeFsrs,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
