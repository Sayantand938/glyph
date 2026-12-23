import 'package:material_ui/material_ui.dart';

import '../../../ui/ui.dart';
import 'note_editor_parts.dart';

/// Tags field with autocomplete over existing tag names, plus live
/// #tag chips below the input.
///
/// The suggestion matches the fragment after the last comma; picking
/// one replaces just that fragment, preserving earlier tags.
class NoteTagsField extends StatelessWidget {
  const NoteTagsField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.allTags,
    required this.errorText,
    required this.maxLength,
    required this.enabled,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final List<String> allTags;
  final String? errorText;
  final int maxLength;
  final bool enabled;

  /// The tag fragment being typed: text after the last comma, trimmed.
  static String tagFragment(String text) {
    final idx = text.lastIndexOf(',');
    return (idx < 0 ? text : text.substring(idx + 1)).trim();
  }

  /// The text written into the tags field when [option] is picked
  /// from the dropdown: the option appended after any comma-separated
  /// tags already entered.
  String _displayTag(String option) {
    final text = controller.text;
    final idx = text.lastIndexOf(',');
    final prefix = idx < 0 ? '' : text.substring(0, idx + 1);
    return prefix.isEmpty ? option : '$prefix $option';
  }

  /// All tags currently entered, split on commas and trimmed.
  static List<String> parseTags(String text) {
    return text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RawAutocomplete<String>(
          textEditingController: controller,
          focusNode: focusNode,
          displayStringForOption: _displayTag,
          optionsBuilder: (value) {
            final fragment = tagFragment(value.text);
            if (fragment.isEmpty) {
              return const Iterable<String>.empty();
            }
            final lower = fragment.toLowerCase();
            return allTags.where(
              (t) =>
                  t.toLowerCase().contains(lower) && t.toLowerCase() != lower,
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            final scheme = Theme.of(context).colorScheme;
            final ink = scheme.onSurface;
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                color: scheme.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  side: BorderSide(color: ink),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    itemBuilder: (context, index) {
                      final option = options.elementAt(index);
                      return InkWell(
                        onTap: () => onSelected(option),
                        mouseCursor: SystemMouseCursors.click,
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        hoverColor: ink.withValues(alpha: 0.12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Text(option, style: TextStyle(color: ink)),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
          fieldViewBuilder: (context, fieldController, fieldFocusNode, _) {
            return AppInput(
              controller: fieldController,
              focusNode: fieldFocusNode,
              hint: 'e.g., algorithms, searching',
              errorText: errorText,
              maxLength: maxLength,
              enabled: enabled,
            );
          },
        ),
        // Live #tag chips under the input.
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final tags = parseTags(controller.text);
            if (tags.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final t in tags) NoteTagChip(label: t)],
              ),
            );
          },
        ),
      ],
    );
  }
}
