import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';

/// Deck info topbar: bare back button and the deck title.
/// Rename / delete live in the actions column below — no kebab here.
class DeckTopbar extends StatelessWidget {
  const DeckTopbar({
    super.key,
    required this.deckName,
    required this.isWide,
    required this.onBack,
  });

  final String deckName;
  final bool isWide;
  final VoidCallback onBack;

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
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            deckName,
            overflow: TextOverflow.ellipsis,
            style: (isWide ? textTheme.headlineLarge : textTheme.headlineMedium)
                ?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.02 * 28,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
