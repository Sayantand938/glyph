import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/tokens.dart';

/// Dialog picking the merge target for a tag. Returns the chosen
/// [TagInfo] via [Navigator.pop], or null if dismissed.
class MergeTagDialog extends StatelessWidget {
  const MergeTagDialog({
    super.key,
    required this.source,
    required this.targets,
  });

  final TagInfo source;
  final List<TagInfo> targets;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      backgroundColor: scheme.surfaceContainer,
      title: Text(
        'Merge "${source.name}" into…',
        style: TextStyle(color: scheme.onSurface),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: targets.length,
          itemBuilder: (context, index) {
            final target = targets[index];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(target),
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                hoverColor: scheme.onSurface.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          target.name,
                          style: TextStyle(color: scheme.onSurface),
                        ),
                      ),
                      Text(
                        '${target.noteCount} '
                        'note${target.noteCount == 1 ? '' : 's'}',
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
