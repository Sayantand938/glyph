import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';

/// Study session header: back button, deck name, progress indicator,
/// and the suspend-card action.
///
/// Navigation is never gated on [grading]: a slow or failed review
/// must not be able to hold the back button hostage. The suspend
/// button dims while busy, but the tap guard lives in the caller's
/// handler — no IgnorePointer wrapper here.
class StudyHeader extends StatelessWidget {
  const StudyHeader({
    super.key,
    required this.deckName,
    required this.isWide,
    required this.inSession,
    required this.grading,
    this.progressLabel,
    required this.onBack,
    required this.onSuspend,
  });

  final String deckName;
  final bool isWide;

  /// Whether a card is currently being shown (controls the progress
  /// indicator and suspend button visibility).
  final bool inSession;

  /// Whether a backend operation is in flight (dims the suspend button).
  final bool grading;

  /// e.g. "3/12" — null when not in session.
  final String? progressLabel;

  final VoidCallback onBack;
  final VoidCallback onSuspend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        AppIconButton(
          icon: Icons.arrow_back,
          tooltip: 'Back',
          bordered: false,
          onTap: onBack,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            deckName,
            overflow: TextOverflow.ellipsis,
            style: (isWide
                    ? textTheme.headlineLarge
                    : textTheme.headlineMedium)
                ?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
        ),
        if (inSession) ...[
          const SizedBox(width: 8),
          Text(
            progressLabel ?? '',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          Opacity(
            opacity: grading ? 0.5 : 1,
            child: AppIconButton(
              icon: Icons.pause_circle_outline,
              tooltip: 'Suspend card',
              onTap: onSuspend,
            ),
          ),
        ],
      ],
    );
  }
}
