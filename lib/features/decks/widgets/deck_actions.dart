import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';
import 'deck_section_label.dart';

/// The actions block on the deck info screen, under its own ACTIONS
/// label: full-width Study now, then two two-column rows
/// (Add note / Browse cards, Rename / Delete).
class DeckActions extends StatelessWidget {
  const DeckActions({
    super.key,
    required this.onStudy,
    required this.onAddNote,
    required this.onBrowse,
    required this.onRename,
    required this.onDelete,
  });

  final VoidCallback onStudy;
  final VoidCallback onAddNote;
  final VoidCallback onBrowse;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DeckSectionLabel('ACTIONS'),
          AppButton(
            label: 'Study now',
            icon: Icons.play_arrow,
            onPressed: onStudy,
            primary: true,
            height: 54,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Add note',
                  icon: Icons.add,
                  onPressed: onAddNote,
                  borderWidth: 2,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppButton(
                  label: 'Browse cards',
                  icon: Icons.format_list_bulleted,
                  onPressed: onBrowse,
                  borderWidth: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Rename deck',
                  icon: Icons.edit_outlined,
                  onPressed: onRename,
                  height: 42,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  background: scheme.surfaceContainer,
                  borderWidth: 2,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppButton(
                  label: 'Delete deck',
                  icon: Icons.delete_outline,
                  onPressed: onDelete,
                  height: 42,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  foreground: scheme.error,
                  borderWidth: 2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
