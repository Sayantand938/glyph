import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/tokens.dart';

/// Opens the add-deck flow: modal dialog on wide (desktop/web) layouts,
/// bottom sheet on compact (phones). Deck creation goes through the
/// [GlyphBackend] contract; refusals surface as form errors, success
/// closes the surface and confirms with a snackbar.
Future<void> showAddDeck(BuildContext context, GlyphBackend backend) async {
  final isWide = MediaQuery.sizeOf(context).width >= 600;

  void onCreated(Deck deck, BuildContext popContext) {
    Navigator.of(popContext).pop();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Deck "${deck.name}" created')));
  }

  if (isWide) {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return Dialog(
          elevation: 0,
          backgroundColor: Colors.transparent,
          child: Container(
            width: 420,
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: scheme.outline),
              boxShadow: hardShadow(scheme),
            ),
            padding: const EdgeInsets.all(24),
            child: AddDeckForm(
              backend: backend,
              onClose: () => Navigator.of(dialogContext).pop(),
              onCreated: (deck) => onCreated(deck, dialogContext),
            ),
          ),
        );
      },
    );
  } else {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
      ),
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        return Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: scheme.outline)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SafeArea(
            top: false,
            child: AddDeckForm(
              backend: backend,
              onClose: () => Navigator.of(sheetContext).pop(),
              onCreated: (deck) => onCreated(deck, sheetContext),
            ),
          ),
        );
      },
    );
  }
}

/// Shared "Add deck" form: title, name input, Cancel and Add buttons.
/// Talks to the backend only through the [GlyphBackend] contract:
/// the name cap comes from [Limits], refusals arrive as [ApiFailure]
/// and surface as the input's error text.
class AddDeckForm extends StatefulWidget {
  const AddDeckForm({
    super.key,
    required this.backend,
    required this.onClose,
    required this.onCreated,
  });

  final GlyphBackend backend;
  final VoidCallback onClose;
  final ValueChanged<Deck> onCreated;

  @override
  State<AddDeckForm> createState() => _AddDeckFormState();
}

class _AddDeckFormState extends State<AddDeckForm> {
  final _controller = TextEditingController();
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _error = null;
      _submitting = true;
    });
    try {
      final deck = await widget.backend.createDeck(_controller.text);
      widget.onCreated(deck);
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Add deck',
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _controller,
          autofocus: true,
          enabled: !_submitting,
          // The cap is served by the backend — never hard-coded here.
          maxLength: widget.backend.limits.deckNameMaxLength,
          buildCounter:
              (
                context, {
                required currentLength,
                required isFocused,
                required maxLength,
              }) {
                return null;
              },
          decoration: InputDecoration(hintText: 'Deck name', errorText: _error),
          style: TextStyle(color: scheme.onSurface),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: _submitting ? null : widget.onClose,
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.onSurface,
                side: BorderSide(color: scheme.outline),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              child: const Text('Add'),
            ),
          ],
        ),
      ],
    );
  }
}
