import 'package:material_ui/material_ui.dart';

import '../../ui/tokens.dart';
import '../../ui/components/app_button.dart';

/// Shared error state: title, user-friendly message, and a retry
/// action. Surfaces [ApiFailure.message] (already safe to show) or any
/// other failure text without raw exception dumps.
///
/// Retry is optional — screens that cannot recover (e.g. a corrupt
/// database file) omit it and offer a way back instead. The retry
/// action is the shared [AppButton] in its primary (ink-filled)
/// form, with the gray-tone shadow and standard hover/press feedback.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.title,
    required this.message,
    this.retryLabel = 'Retry',
    this.onRetry,
  });

  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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
                Icons.error_outline,
                size: 40,
                color: scheme.onSurface.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 20),
                AppButton(
                  label: retryLabel,
                  onPressed: onRetry,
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
