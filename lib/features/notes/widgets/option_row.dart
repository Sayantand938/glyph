import 'package:material_ui/material_ui.dart';

import '../../../ui/tokens.dart';
import '../../../ui/components/app_input.dart';

/// One option row of the note form — the add/edit comp's structure
/// (number badge button + input + ANSWER pill) ported to the app's
/// neo-brutalist language: canvas fill, 4px radius, ink border and a
/// solid hard shadow that never moves.
///
/// Like the other editor inputs, the row is a precision target and
/// never shifts under the cursor: hover leaves the layout untouched
/// and focus-within (the inner field focused) thickens the border
/// with an inner ring overlay instead of a layout border, so the
/// row, its text and the rows below stay pixel-stable while clicking
/// into the input.
///
/// The badge inverts to solid ink on hover (the app's clear-button
/// pattern) and stays inverted while the row is the correct answer;
/// the correct row also gets a 2px ink border and an ANSWER chip.
class OptionRow extends StatefulWidget {
  const OptionRow({
    super.key,
    required this.index,
    required this.controller,
    required this.focusNode,
    required this.isCorrect,
    required this.onMarkCorrect,
    this.errorText,
    this.maxLength,
    this.enabled = true,
  });

  final int index;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isCorrect;
  final VoidCallback onMarkCorrect;
  final String? errorText;
  final int? maxLength;
  final bool enabled;

  @override
  State<OptionRow> createState() => _OptionRowState();
}

class _OptionRowState extends State<OptionRow> {
  bool _focused = false;
  bool _badgeHovered = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant OptionRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onFocusChanged);
      widget.focusNode.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChanged);
    super.dispose();
  }

  void _onFocusChanged() {
    final focused = widget.focusNode.hasFocus;
    if (focused != _focused) {
      setState(() => _focused = focused);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final canvas = scheme.surface;
    final isCorrect = widget.isCorrect;

    final badgeInverted = isCorrect || (_badgeHovered && widget.enabled);
    // A correct row already carries a 2px layout border, so the
    // focus ring only appears on plain rows.
    final showFocusRing = _focused && !isCorrect;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: canvas,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: ink, width: isCorrect ? 2 : 1),
                boxShadow: hardShadow(scheme),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Number badge — click marks this option correct.
                    // Inverts to solid ink on hover and while correct.
                    Semantics(
                      button: true,
                      label: 'Mark option ${widget.index} as correct answer',
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        onEnter: (_) => setState(() => _badgeHovered = true),
                        onExit: (_) => setState(() => _badgeHovered = false),
                        child: GestureDetector(
                          onTap: widget.enabled ? widget.onMarkCorrect : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 100),
                            width: 52,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: badgeInverted ? ink : Colors.transparent,
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(AppTokens.radiusSm),
                                bottomLeft: Radius.circular(AppTokens.radiusSm),
                              ),
                              border: Border(right: BorderSide(color: ink)),
                            ),
                            child: Text(
                              '${widget.index}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: badgeInverted ? canvas : ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: widget.controller,
                        focusNode: widget.focusNode,
                        enabled: widget.enabled,
                        maxLength: widget.maxLength,
                        buildCounter: appNoCounter,
                        decoration: InputDecoration(
                          hintText: 'Option ${widget.index}',
                          hintStyle: TextStyle(
                            color: ink.withValues(alpha: 0.55),
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        style: TextStyle(color: ink, fontSize: 15, height: 1.5),
                      ),
                    ),
                    if (isCorrect)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                              border: Border.all(color: ink),
                            ),
                            child: Text(
                              'ANSWER',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Focus ring: a second 1px ring painted just inside the
            // layout border, faded in on focus-within — the border
            // looks 2px thick without the layout ever changing.
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: showFocusRing ? 1 : 0,
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOut,
                  child: Container(
                    margin: const EdgeInsets.all(1),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      border: Border.all(color: ink),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (widget.errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(
              widget.errorText!,
              style: TextStyle(color: scheme.error, fontSize: 12),
            ),
          ),
      ],
    );
  }
}
