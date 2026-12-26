import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// A single option input row in the add/edit note form.
/// Square numbered badge (click to mark correct) + borderless text input.
/// Mirrors React AddNotePage.jsx: surface bg + faint border; selected =
/// 2px bright green border + tinted badge; focused = green border + ring.
class NoteOptionBox extends StatelessWidget {
  final int index;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSelected;
  final bool isFocused;
  final VoidCallback onSelect;

  const NoteOptionBox({
    super.key,
    required this.index,
    required this.controller,
    required this.focusNode,
    required this.isSelected,
    required this.isFocused,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.themeColors;
    final n = index + 1;

    Color borderColor;
    double borderWidth;
    if (isSelected) {
      borderColor = colors.textPrimary; // React: border-2 border-term-green
      borderWidth = 2;
    } else if (isFocused) {
      borderColor = colors.textPrimary; // React: focus-within:border-term-green
      borderWidth = 1;
    } else {
      borderColor = colors.borderColor; // React: border-term-faint
      borderWidth = 1;
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceBg, // React: rows always bg-term-surface
        border: Border.all(color: borderColor, width: borderWidth),
        borderRadius: BorderRadius.circular(colors.borderRadius),
        // React: .glow outer shadow on unselected rows (inset unsupported),
        // green ring when focused, none when selected.
        boxShadow: isSelected
            ? null
            : isFocused
                ? [BoxShadow(color: colors.textPrimary.withValues(alpha: 0.3), blurRadius: 4)]
                : [const BoxShadow(color: Color(0x1A00FF41), blurRadius: 8)],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: onSelect,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                // React: selected = bg-term-green/10 + border-term-green;
                // normal = bg-term-surface, no border. Text always bright.
                color: isSelected ? const Color(0x1A00FF41) : colors.surfaceBg,
                borderRadius: BorderRadius.circular(colors.borderRadius * 0.75),
                border: isSelected
                    ? Border.all(color: colors.textPrimary, width: 1)
                    : null,
              ),
              child: Center(
                child: Text(
                  '$n',
                  style: context.textBody.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              style: context.textBody,
              decoration: InputDecoration(
                hintText: 'Option $n...',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                hintStyle: context.textBodyFaint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
