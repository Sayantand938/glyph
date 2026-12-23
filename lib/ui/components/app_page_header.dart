import 'package:material_ui/material_ui.dart';

import 'app_icon_button.dart';

/// Standard page header: a back button, the page title, and optional
/// trailing actions.
///
/// The title uses the wide/narrow text scale from the theme and
/// ellipsizes on overflow. Trailing actions sit in a [Row] after the
/// title.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    required this.isWide,
    this.onBack,
    this.actions,
    this.backTooltip = 'Back',
  });

  final String title;
  final bool isWide;

  /// Called when the back button is tapped. Defaults to popping the
  /// nearest route.
  final VoidCallback? onBack;

  /// Optional trailing widgets (e.g. action buttons) placed after
  /// the title.
  final List<Widget>? actions;

  final String backTooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        AppIconButton(
          icon: Icons.arrow_back,
          tooltip: backTooltip,
          bordered: false,
          onTap: onBack ?? () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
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
        ...?actions,
      ],
    );
  }
}
