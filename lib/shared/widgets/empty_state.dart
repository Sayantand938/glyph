import 'package:material_ui/material_ui.dart';

import '../../ui/tokens.dart';
import '../../ui/components/app_button.dart';

/// Shared empty state: icon, title, subtitle, and an optional action
/// button. Rendered as a brutalist card — the same visual language as
/// the deck table rows: square corners, hard shadow, monochrome.
/// The action is the shared [AppButton] in its primary (ink-
/// filled) form, so it carries the gray-tone shadow and the standard
/// hover/press feedback like every other primary button.
///
/// Use this whenever a screen has zero content to show, instead of
/// hand-rolling a placeholder per screen.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// Optional call-to-action. Both [actionLabel] and [onAction] must be
  /// provided for the button to appear.
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final actionLabel = this.actionLabel;
    final onAction = this.onAction;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: scheme.outlineVariant),
            boxShadow: hardShadow(scheme),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 40,
                color: scheme.onSurface.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                AppButton(
                  label: actionLabel,
                  onPressed: onAction,
                  primary: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
