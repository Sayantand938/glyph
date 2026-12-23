import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// Hidden maxLength counter — same signature the theme expects.
/// Shared by every text field that caps length.
Widget? appNoCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) {
  return null;
}

/// A text field in the app's neo-brutalist language: canvas fill,
/// 4px radius, 1px ink border and a solid 4px hard shadow that never
/// moves.
///
/// Unlike buttons and cards, a text input is a precision target, so
/// it must not shift under the cursor: hover leaves the layout
/// untouched, and focus thickens the border with an inner ring
/// overlay rather than a layout border — the box, the text and the
/// rows below stay pixel-stable while clicking into the field.
/// Per-field error text renders below the field. The length cap
/// arrives from the caller — never hard-coded here.
///
/// The editing behavior stays on a real [TextField] (controllers,
/// selection, IME, semantics); this widget owns only the visual
/// shell and the focus feedback.
class AppInput extends StatefulWidget {
  const AppInput({
    super.key,
    required this.controller,
    required this.hint,
    this.errorText,
    this.maxLength,
    this.enabled = true,
    this.focusNode,
    this.minLines,
    this.maxLines = 1,
    this.autofocus = false,
    this.onSubmitted,
    this.onChanged,
    this.prefixIcon,
    this.suffixIcon,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String hint;
  final String? errorText;
  final int? maxLength;
  final bool enabled;
  final FocusNode? focusNode;

  /// Multi-line support: fields that carry rich content pass
  /// [minLines]/[maxLines] so markdown blocks, csv fences and display
  /// math can be authored in the UI. Single-line is the default.
  final int? minLines;
  final int? maxLines;

  /// Passed through to the inner [TextField].
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;

  /// Optional leading/trailing widgets inside the field's padding
  /// (search icon, clear button, etc.). Rendered via [InputDecoration]
  /// so they sit inside the border, not outside it.
  final Widget? prefixIcon;
  final Widget? suffixIcon;

  @override
  State<AppInput> createState() => _AppInputState();
}

class _AppInputState extends State<AppInput> {
  late final FocusNode _internalNode = FocusNode();
  bool _focused = false;

  FocusNode get _node => widget.focusNode ?? _internalNode;

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant AppInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalNode).removeListener(_onFocusChanged);
      _node.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    _node.removeListener(_onFocusChanged);
    _internalNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    final focused = _node.hasFocus;
    if (focused != _focused) {
      setState(() => _focused = focused);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: ink),
                boxShadow: hardShadow(scheme),
              ),
              child: TextField(
                controller: widget.controller,
                focusNode: _node,
                enabled: widget.enabled,
                autofocus: widget.autofocus,
                maxLength: widget.maxLength,
                minLines: widget.minLines,
                maxLines: widget.maxLines,
                onSubmitted: widget.onSubmitted,
                onChanged: widget.onChanged,
                textInputAction: widget.textInputAction,
                buildCounter: appNoCounter,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: TextStyle(color: ink.withValues(alpha: 0.55)),
                  hintMaxLines: (widget.minLines ?? 1) > 1 ? 2 : 1,
                  prefixIcon: widget.prefixIcon,
                  suffixIcon: widget.suffixIcon,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                style: TextStyle(color: ink, fontSize: 15, height: 1.5),
              ),
            ),
            // Focus ring: a second 1px ring painted just inside the
            // layout border. It fades in on focus, so the border
            // looks 2px thick without the layout ever changing.
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _focused ? 1 : 0,
                  duration: AppTokens.liftDuration,
                  curve: AppTokens.liftCurve,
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
