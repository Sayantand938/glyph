import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';

/// FSRS section of Settings: review-count progress toward the
/// optimization gate, the active weights (read-only), and the
/// Optimize now action with its loss-trace result.
class SettingsFsrsSection extends StatelessWidget {
  const SettingsFsrsSection({
    super.key,
    required this.reviewCount,
    required this.fsrsWeights,
    required this.loading,
    required this.optimizing,
    required this.lastResult,
    required this.threshold,
    required this.onOptimize,
  });

  final int reviewCount;
  final List<double> fsrsWeights;
  final bool loading;
  final bool optimizing;
  final OptimizationResult? lastResult;

  /// Minimum reviews required to unlock optimization, from
  /// [Limits.fsrsOptimizationMinReviews].
  final int threshold;

  final VoidCallback onOptimize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final progress = threshold == 0
        ? 1.0
        : (reviewCount / threshold).clamp(0.0, 1.0);
    final unlocked = reviewCount >= threshold;
    final result = lastResult;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'FSRS scheduling',
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: scheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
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
              if (loading)
                const Center(child: CircularProgressIndicator())
              else ...[
                Text(
                  '$reviewCount / $threshold reviews',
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
                      : '${threshold - reviewCount} more reviews to unlock optimization',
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
                  fsrsWeights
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
                    label: optimizing ? 'Optimizing…' : 'Optimize now',
                    icon: Icons.tune,
                    primary: true,
                    onPressed: (unlocked && !optimizing) ? onOptimize : null,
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
