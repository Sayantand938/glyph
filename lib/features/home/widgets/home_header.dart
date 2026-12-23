import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/components/app_icon_button.dart';
import '../../settings/settings_page.dart';

/// Home header: brand name on the left, settings gear on the right.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.backend,
    required this.isWide,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final GlyphBackend backend;
  final bool isWide;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Text(
          'Glyph',
          style: (isWide ? textTheme.headlineLarge : textTheme.headlineMedium)
              ?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
                color: scheme.onSurface,
              ),
        ),
        const Spacer(),
        AppIconButton(
          icon: Icons.settings_outlined,
          tooltip: 'Settings',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsPage(
                  backend: backend,
                  initialThemeMode: themeMode,
                  onThemeModeChanged: onThemeModeChanged,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
