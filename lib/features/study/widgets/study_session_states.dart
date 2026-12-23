import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';

/// "All caught up" — the deck had no due cards when the session
/// started. Shows the next-due hint when the backend provided one.
class StudyAllCaughtUp extends StatelessWidget {
  const StudyAllCaughtUp({
    super.key,
    required this.nextDueAt,
    required this.onBack,
  });

  final DateTime? nextDueAt;
  final VoidCallback onBack;

  /// Local-time formatting for the next-due hint: yyyy-MM-dd HH:mm.
  static String formatNextDue(DateTime due) {
    final local = due.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final nextDue = nextDueAt;
    return EmptyState(
      icon: Icons.check_circle_outline,
      title: 'All caught up',
      subtitle: nextDue != null
          ? 'No cards are due right now. Next review: ${formatNextDue(nextDue)}'
          : 'No cards are waiting for review in this deck.',
      actionLabel: 'Back to deck',
      onAction: onBack,
    );
  }
}

/// "Session complete" — the queue ran out (or was emptied by
/// suspending). Shows the pass/fail tally.
class StudySessionComplete extends StatelessWidget {
  const StudySessionComplete({
    super.key,
    required this.passed,
    required this.failed,
    required this.onBack,
  });

  final int passed;
  final int failed;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.flag_outlined,
      title: 'Session complete',
      subtitle: '$passed passed · $failed failed',
      actionLabel: 'Back to deck',
      onAction: onBack,
    );
  }
}
