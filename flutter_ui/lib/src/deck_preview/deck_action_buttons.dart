import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/app_icon.dart';

/// 2x2 grid of action buttons: Study New, Study Due, Browse, Add Note.
/// All four render identically (React ActionButtons.jsx: all .btn) —
/// colors, border and text come from the central filledButtonTheme.
class DeckActionButtons extends StatelessWidget {
  final VoidCallback onStudyNew;
  final VoidCallback onStudyDue;
  final VoidCallback onBrowse;
  final VoidCallback onAddNote;

  const DeckActionButtons({
    super.key,
    required this.onStudyNew,
    required this.onStudyDue,
    required this.onBrowse,
    required this.onAddNote,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                label: 'Study New',
                icon: AppIconName.zap,
                onTap: onStudyNew,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionButton(
                label: 'Study Due',
                icon: AppIconName.clock,
                onTap: onStudyDue,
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
                onTap: onBrowse,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionButton(
                label: 'Add Note',
                icon: AppIconName.plus,
                onTap: onAddNote,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final AppIconName icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    // Outlined .btn look (bg, border, bold wide-spaced text) comes from the
    // central filledButtonTheme — same as every other content button.
    return FilledButton(
      onPressed: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIcon(icon, size: 16, color: colors.textPrimary),
          const SizedBox(width: 8),
          Text(
            label.toUpperCase(),
            style: context.textBody.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
