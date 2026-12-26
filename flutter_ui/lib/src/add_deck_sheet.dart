import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'database_provider.dart';

/// Shows the "Add Deck" UI.
///
/// On mobile (narrow screens) this is a bottom sheet.
/// On desktop (wide screens) this is a centered dialog.
/// Uses M3 showModalBottomSheet / Dialog for behavior,
/// theme for visual styling.
/// Mirrors React's AddDeckModal.jsx.
Future<void> showAddDeckSheet(BuildContext context, {VoidCallback? onSaved}) {
  final width = MediaQuery.of(context).size.width;
  final isMobile = width < 600;

  if (isMobile) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _AddDeckContent(onSaved: onSaved),
    );
  }

  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      child: SizedBox(
        width: 400,
        child: _AddDeckContent(onSaved: onSaved),
      ),
    ),
  );
}

class _AddDeckContent extends StatefulWidget {
  final VoidCallback? onSaved;

  const _AddDeckContent({this.onSaved});

  @override
  State<_AddDeckContent> createState() => _AddDeckContentState();
}

class _AddDeckContentState extends State<_AddDeckContent> {
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _controller.text.trim();
    if (name.isEmpty || _saving) return;

    setState(() => _saving = true);
    try {
      final db = await DatabaseProvider.instance;
      await db.createDeck(name);
      widget.onSaved?.call();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: isMobile ? 12 : 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle (mobile only)
          if (isMobile)
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.zinc700,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

          Text('Add Deck', style: AppText.modalTitle),
          const SizedBox(height: 4),
          Text(
            'Give your new deck a name.',
            style: AppText.modalSubtitle,
          ),
          const SizedBox(height: 20),

          // M3 TextField — fill color overridden for modal context
          TextField(
            controller: _controller,
            autofocus: true,
            style: AppText.body,
            decoration: InputDecoration(
              hintText: 'Deck name...',
              fillColor: AppColors.zinc950,
              hintStyle: AppText.bodyFaint,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // M3 TextButton — ghost style from theme
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              // M3 FilledButton — blue style from theme
              FilledButton(
                onPressed:
                    _controller.text.trim().isEmpty || _saving ? null : _save,
                child: Text(_saving ? 'Saving...' : 'Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
