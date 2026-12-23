import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';

/// Appearance section of Settings: the light/dark/system theme
/// switcher inside a brutalist card.
class SettingsAppearanceSection extends StatelessWidget {
  const SettingsAppearanceSection({
    super.key,
    required this.themeMode,
    required this.isWide,
    required this.onChanged,
  });

  final ThemeMode themeMode;
  final bool isWide;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel(textTheme, scheme, 'Appearance'),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            border: Border.all(color: scheme.outlineVariant),
            boxShadow: hardShadow(scheme),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Theme',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              AppSegmentedButton<ThemeMode>(
                // Segment height is driven by content intrinsics in this
                // material_ui version, so fixed-height boxes force 64px
                // total (48px content + 16px padding = 64px total).
                segments: [
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.light,
                    icon: const SizedBox(
                      height: 48,
                      child: Center(
                        child: Icon(Icons.light_mode_outlined, size: 20),
                      ),
                    ),
                    label: isWide
                        ? const SizedBox(
                            height: 48,
                            child: Center(child: Text('Light')),
                          )
                        : null,
                    tooltip: 'Light',
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.dark,
                    icon: const SizedBox(
                      height: 48,
                      child: Center(
                        child: Icon(Icons.dark_mode_outlined, size: 20),
                      ),
                    ),
                    label: isWide
                        ? const SizedBox(
                            height: 48,
                            child: Center(child: Text('Dark')),
                          )
                        : null,
                    tooltip: 'Dark',
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.system,
                    icon: const SizedBox(
                      height: 48,
                      child: Center(
                        child: Icon(
                          Icons.brightness_auto_outlined,
                          size: 20,
                        ),
                      ),
                    ),
                    label: isWide
                        ? const SizedBox(
                            height: 48,
                            child: Center(child: Text('System')),
                          )
                        : null,
                    tooltip: 'System',
                  ),
                ],
                selected: {themeMode},
                onSelectionChanged: (selection) {
                  onChanged(selection.first);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _sectionLabel(
    TextTheme textTheme,
    ColorScheme scheme,
    String text,
  ) {
    return Text(
      text,
      style: textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: scheme.onSurface.withValues(alpha: 0.7),
      ),
    );
  }
}
