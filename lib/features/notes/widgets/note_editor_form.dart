import 'dart:async';

import 'package:flutter/services.dart';
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_clipboard/super_clipboard.dart';

import '../../../shared/media/media_scope.dart';
import '../../../ui/components/app_button.dart';
import '../../../shared/widgets/rich_content.dart';
import '../../../ui/tokens.dart';
import '../../../ui/components/app_input.dart';
import 'option_row.dart';

/// The strict-schema note form: question, option_1..4, answer (1–4),
/// explanation, tags, plus Cancel/Add (or Cancel/Save in edit mode).
///
/// The layout follows the add/edit note comp — header-toggled
/// Edit/Preview modes, labeled sections, option rows with number-badge
/// answer buttons, live tag chips and a Ctrl+Enter shortcut hint —
/// ported to the app's neo-brutalist language: canvas fills, 4px
/// radii, ink borders and solid hard shadows instead of the comp's
/// soft glass styling.
///
/// Owns the field controllers and the submit flow. Creation goes through
/// the [GlyphBackend] contract — the backend validates the schema and
/// generates the card (1:1 for now) in the same transaction. When
/// [note] is set the form runs in EDIT mode: fields are prefilled and
/// submit calls [GlyphBackend.updateNote], which leaves the card's FSRS
/// schedule untouched. Refusals surface per-field via [ApiFailure.field];
/// field caps come from [Limits]. On success the route pops with the
/// created/updated [Note].
///
/// Rich content: when [previewMode] is set (toggled from the host
/// screen's header) the form renders the fields through [RichContent]
/// (markdown, math, csv, images) live as the user types. Ctrl/Cmd+V
/// with an image on the clipboard saves it to the media store and
/// inserts a `![](media/<ref>)` reference at the cursor of the focused
/// field — image bytes never touch the database. Ctrl/Cmd+Enter
/// submits.
class NoteEditorForm extends StatefulWidget {
  const NoteEditorForm({
    super.key,
    required this.backend,
    required this.deckId,
    required this.previewMode,
    this.note,
    this.onSubmittingChanged,
  });

  final GlyphBackend backend;
  final int deckId;

  /// When true the form renders the live rich preview instead of the
  /// editable fields. Owned by the host screen's header toggle.
  final bool previewMode;

  /// The note being edited. Null runs the form in create mode.
  final Note? note;

  /// Notified when a submit starts/finishes, so the host screen can
  /// disable its back button while a creation is in flight.
  final ValueChanged<bool>? onSubmittingChanged;

  @override
  State<NoteEditorForm> createState() => _NoteEditorFormState();
}

class _NoteEditorFormState extends State<NoteEditorForm> {
  final _question = TextEditingController();
  final _option1 = TextEditingController();
  final _option2 = TextEditingController();
  final _option3 = TextEditingController();
  final _option4 = TextEditingController();
  final _explanation = TextEditingController();
  final _tags = TextEditingController();

  late final List<TextEditingController> _controllers = [
    _question,
    _option1,
    _option2,
    _option3,
    _option4,
    _explanation,
    _tags,
  ];
  late final List<FocusNode> _focusNodes = List.generate(
    _controllers.length,
    (_) => FocusNode(),
  );

  /// The controller of the currently focused field — paste target.
  TextEditingController? _activeController;

  /// Which option is correct — 1..[Limits.answerOptionCount].
  int _answer = 1;

  /// Per-field refusal messages, keyed by [ApiFailure.field].
  final Map<String, String> _errors = {};
  String? _generalError;
  bool _submitting = false;

  /// All existing tag names, for autocomplete on the tags field.
  List<String> _allTags = [];

  /// Clipboard image formats accepted on paste, in priority order,
  /// paired with the file extension used in the media store.
  static const _imageFormats = [
    (Formats.png, 'png'),
    (Formats.jpeg, 'jpg'),
    (Formats.webp, 'webp'),
    (Formats.gif, 'gif'),
  ];

  @override
  void initState() {
    super.initState();
    // Edit mode: prefill every field from the existing note.
    final note = widget.note;
    if (note != null) {
      _question.text = note.question;
      _option1.text = note.option1;
      _option2.text = note.option2;
      _option3.text = note.option3;
      _option4.text = note.option4;
      _explanation.text = note.explanation;
      _tags.text = note.tags;
      _answer = note.answer;
    }
    // Track which field is focused so image paste lands there.
    for (var i = 0; i < _focusNodes.length; i++) {
      final index = i;
      _focusNodes[i].addListener(() {
        if (_focusNodes[index].hasFocus) {
          _activeController = _controllers[index];
        }
      });
    }
    unawaited(_loadTags());
  }

  Future<void> _loadTags() async {
    try {
      final list = await widget.backend.listTags();
      if (!mounted) return;
      setState(() {
        _allTags = list.items.map((t) => t.name).toList();
      });
    } on ApiFailure {
      // Autocomplete is best-effort; the field still accepts free text.
    }
  }

  /// The tag fragment being typed: text after the last comma, trimmed.
  static String _tagFragment(String text) {
    final idx = text.lastIndexOf(',');
    return (idx < 0 ? text : text.substring(idx + 1)).trim();
  }

  /// The text written into the tags field when [option] is picked
  /// from the dropdown: the option appended after any comma-separated
  /// tags already entered. RawAutocomplete computes
  /// [RawAutocomplete.displayStringForOption] BEFORE overwriting the
  /// field on selection, so this still sees the typed text. (The old
  /// onSelected merge ran after the overwrite — _select writes the
  /// bare option first — which wiped the earlier tags.) The dropdown
  /// itself renders bare option names via optionsViewBuilder.
  String _displayTag(String option) {
    final text = _tags.text;
    final idx = text.lastIndexOf(',');
    final prefix = idx < 0 ? '' : text.substring(0, idx + 1);
    return prefix.isEmpty ? option : '$prefix $option';
  }

  /// All tags currently entered, split on commas and trimmed.
  static List<String> _parseTags(String text) {
    return text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
  }

  @override
  void dispose() {
    for (final node in _focusNodes) {
      node.dispose();
    }
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _setSubmitting(bool value) {
    setState(() => _submitting = value);
    widget.onSubmittingChanged?.call(value);
  }

  /// Ctrl/Cmd+Enter submits; Ctrl/Cmd+V pastes a clipboard image into
  /// the focused field. Other key events are never consumed — text
  /// paste proceeds through the normal shortcut path untouched, and an
  /// image-only clipboard simply has no text to paste.
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final modifier =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    if (!modifier) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      unawaited(_submit());
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyV) {
      unawaited(_pasteImageFromClipboard());
    }
    return KeyEventResult.ignored;
  }

  Future<void> _pasteImageFromClipboard() async {
    final store = MediaScope.maybeOf(context);
    final clipboard = SystemClipboard.instance;
    if (store == null || clipboard == null) return;

    final reader = await clipboard.read();
    if (!mounted) return;

    for (final (format, ext) in _imageFormats) {
      if (!reader.canProvide(format)) continue;
      reader.getFile(format, (file) async {
        final bytes = await file.readAll();
        final ref = await store.saveImage(bytes, ext);
        if (!mounted) return;
        _insertAtCursor(_activeController ?? _question, '![]($ref)');
      });
      return;
    }
  }

  /// Inserts [text] at the cursor (replacing any selection) in
  /// [controller], keeping the cursor after the inserted text.
  void _insertAtCursor(TextEditingController controller, String text) {
    final selection = controller.selection;
    final start = selection.isValid ? selection.start : controller.text.length;
    final end = selection.isValid ? selection.end : controller.text.length;
    final newText = controller.text.replaceRange(start, end, text);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + text.length),
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _errors.clear();
      _generalError = null;
    });
    _setSubmitting(true);
    try {
      final input = NoteInput(
        question: _question.text,
        option1: _option1.text,
        option2: _option2.text,
        option3: _option3.text,
        option4: _option4.text,
        answer: _answer,
        explanation: _explanation.text,
        tags: _tags.text,
      );
      final editing = widget.note;
      final note = editing != null
          ? await widget.backend.updateNote(editing.id, input)
          : await widget.backend.createNote(widget.deckId, input);
      if (!mounted) return;
      // Pop with the resulting note — the caller confirms with a snackbar.
      Navigator.of(context).pop(note);
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.field != null) {
          _errors[e.field!] = e.message;
        } else {
          _generalError = e.message;
        }
      });
      _setSubmitting(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Focus(
      onKeyEvent: _onKeyEvent,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 600;
          // Both modes sit directly on the grid — every element
          // carries its own ink border and hard shadow, the same
          // pattern as the deck info stat cards.
          return widget.previewMode
              ? _buildPreview(scheme)
              : _buildForm(scheme, wide);
        },
      ),
    );
  }

  Widget _buildForm(ColorScheme scheme, bool wide) {
    final ink = scheme.onSurface;
    final limits = widget.backend.limits;
    final enabled = !_submitting;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeader(label: 'QUESTION', hint: 'Required'),
        AppInput(
          controller: _question,
          focusNode: _focusNodes[0],
          hint: 'e.g., What is the time complexity of binary search on a sorted array?',
          errorText: _errors['question'],
          maxLength: limits.noteFieldMaxLength,
          enabled: enabled,
          minLines: 3,
          maxLines: 6,
        ),
        const SizedBox(height: 22),
        const _SectionHeader(
          label: 'OPTIONS',
          hint: 'Click 1–4 to mark correct answer',
        ),
        for (var i = 1; i <= limits.answerOptionCount; i++) ...[
          OptionRow(
            index: i,
            controller: _controllers[i],
            focusNode: _focusNodes[i],
            isCorrect: _answer == i,
            onMarkCorrect: () => setState(() => _answer = i),
            errorText: _errors['option_$i'],
            maxLength: limits.noteFieldMaxLength,
            enabled: enabled,
          ),
          const SizedBox(height: 10),
        ],
        if (_errors['answer'] != null)
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 4),
            child: Text(
              _errors['answer']!,
              style: TextStyle(color: scheme.error, fontSize: 12),
            ),
          ),
        const SizedBox(height: 12),
        const _SectionHeader(label: 'EXPLANATION', hint: 'Optional'),
        AppInput(
          controller: _explanation,
          focusNode: _focusNodes[5],
          hint: 'Why is this option correct? Add a brief note or derivation...',
          errorText: _errors['explanation'],
          maxLength: limits.noteFieldMaxLength,
          enabled: enabled,
          minLines: 4,
          maxLines: 10,
        ),
        const SizedBox(height: 22),
        const _SectionHeader(label: 'TAGS', hint: 'Comma-separated'),
        // Tags field with autocomplete over existing tag names. The
        // suggestion matches the fragment after the last comma;
        // picking one replaces just that fragment.
        RawAutocomplete<String>(
          textEditingController: _tags,
          focusNode: _focusNodes[6],
          displayStringForOption: _displayTag,
          optionsBuilder: (value) {
            final fragment = _tagFragment(value.text);
            if (fragment.isEmpty) {
              return const Iterable<String>.empty();
            }
            final lower = fragment.toLowerCase();
            return _allTags.where(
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
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
            return AppInput(
              controller: controller,
              focusNode: focusNode,
              hint: 'e.g., algorithms, searching',
              errorText: _errors['tags'],
              maxLength: limits.noteTagsMaxLength,
              enabled: enabled,
            );
          },
        ),
        // Live #tag chips under the input, per the comp.
        ListenableBuilder(
          listenable: _tags,
          builder: (context, _) {
            final tags = _parseTags(_tags.text);
            if (tags.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final t in tags) _TagChip(label: t)],
              ),
            );
          },
        ),
        if (_generalError != null) ...[
          const SizedBox(height: 16),
          Text(
            _generalError!,
            style: TextStyle(color: scheme.error, fontSize: 12),
          ),
        ],
        const SizedBox(height: 24),
        Container(height: 1, color: ink.withValues(alpha: 0.35)),
        const SizedBox(height: 20),
        Row(
          children: [
            if (wide) ...[
              const _Kbd('Ctrl'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '+',
                  style: TextStyle(
                    color: ink.withValues(alpha: 0.35),
                    fontSize: 12,
                  ),
                ),
              ),
              const _Kbd('Enter'),
              const SizedBox(width: 6),
              Text(
                'to save',
                style: TextStyle(
                  color: ink.withValues(alpha: 0.35),
                  fontSize: 12,
                ),
              ),
            ],
            const Spacer(),
            AppButton(
              label: 'Cancel',
              onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 10),
            AppButton(
              label: widget.note != null ? 'Save' : 'Add',
              primary: true,
              onPressed: _submitting ? null : _submit,
            ),
          ],
        ),
      ],
    );
  }

  /// Live rich preview of the note being written, per the comp's
  /// structure ported to app style: question, all options as ink-
  /// bordered hard-shadow cards (the correct one inverted to solid
  /// ink), the explanation in a left-accented card, and tag chips.
  /// Rebuilds on every keystroke via the controllers as listenables.
  Widget _buildPreview(ColorScheme scheme) {
    final ink = scheme.onSurface;
    // The controllers are this form's own state; how many options
    // exist is the backend's call (Limits.answerOptionCount).
    final options = [_option1, _option2, _option3, _option4]
        .take(widget.backend.limits.answerOptionCount)
        .toList();
    return ListenableBuilder(
      listenable: Listenable.merge(_controllers),
      builder: (context, _) {
        final question = _question.text.trim();
        final explanation = _explanation.text.trim();
        final tags = _parseTags(_tags.text);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SectionHeader(
              label: 'CARD PREVIEW',
              hint: 'Correct answer highlighted',
            ),
            if (question.isEmpty)
              Text(
                'Your question will appear here...',
                style: TextStyle(
                  color: ink.withValues(alpha: 0.35),
                  fontSize: 15,
                ),
              )
            else
              RichContent(
                text: question,
                textStyle: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                  color: ink,
                ),
              ),
            const SizedBox(height: 20),
            for (var i = 0; i < options.length; i++) ...[
              _PreviewOption(
                index: i + 1,
                text: options[i].text,
                isCorrect: _answer == i + 1,
              ),
              const SizedBox(height: 10),
            ],
            if (explanation.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border(
                    top: BorderSide(color: ink),
                    right: BorderSide(color: ink),
                    bottom: BorderSide(color: ink),
                    left: BorderSide(color: ink, width: 3),
                  ),
                  boxShadow: hardShadow(scheme),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EXPLANATION',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.32,
                        color: ink.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    RichContent(
                      text: explanation,
                      textStyle: TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final t in tags) _TagChip(label: t)],
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Uppercase section label with a right-aligned muted hint — the app's
/// stat-group header style (11px, w600, 1.32 letter-spacing, ink 0.6).
/// The hint ellipsizes on narrow widths instead of overflowing.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, this.hint});

  final String label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final hint = this.hint;
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.32,
              color: ink.withValues(alpha: 0.6),
            ),
          ),
          if (hint != null) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hint,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: ink.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A `#tag` chip in the app's flag-chip style: canvas fill, 3px
/// radius, subtle ink border.
class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: ink.withValues(alpha: 0.35)),
      ),
      child: Text('#$label', style: TextStyle(fontSize: 12, color: ink)),
    );
  }
}

/// A keyboard-key cap for the shortcut hint row.
class _Kbd extends StatelessWidget {
  const _Kbd(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: ink.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, color: ink.withValues(alpha: 0.6)),
      ),
    );
  }
}

/// One option card in the preview: canvas with an ink border and hard
/// shadow; the correct option inverts to solid ink with canvas text.
class _PreviewOption extends StatelessWidget {
  const _PreviewOption({
    required this.index,
    required this.text,
    required this.isCorrect,
  });

  final int index;
  final String text;
  final bool isCorrect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final canvas = scheme.surface;
    final fg = isCorrect ? canvas : ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isCorrect ? ink : canvas,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: ink, width: isCorrect ? 2 : 1),
        // An ink-filled (correct) card can't cast an ink shadow — it
        // would merge into the fill — so it casts a gray-tone shadow.
        boxShadow: isCorrect ? hardShadowGray(scheme) : hardShadow(scheme),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$index.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: fg.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: RichContent(
              text: text.trim().isEmpty ? 'Option $index' : text,
              textStyle: TextStyle(
                fontSize: 15,
                height: 1.5,
                fontWeight: isCorrect ? FontWeight.w600 : FontWeight.w400,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
