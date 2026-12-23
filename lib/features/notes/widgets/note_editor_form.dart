import 'dart:async';

import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import 'note_editor_form_body.dart';
import 'note_editor_preview.dart';
import 'note_editor_shortcuts.dart';

/// The strict-schema note form: question, option_1..4, answer (1–4),
/// explanation, tags, plus Cancel/Add (or Cancel/Save in edit mode).
///
/// Owns the field controllers and the submit flow. Creation goes
/// through the [GlyphBackend] contract — the backend validates the
/// schema and generates the card (1:1 for now) in the same
/// transaction. When [note] is set the form runs in EDIT mode: fields
/// are prefilled and submit calls [GlyphBackend.updateNote], which
/// leaves the card's FSRS schedule untouched. Refusals surface
/// per-field via [ApiFailure.field]; field caps come from [Limits].
/// On success the route pops with the created/updated [Note].
///
/// When [previewMode] is set (toggled from the host screen's header)
/// the form renders [NoteEditorPreview] (markdown, math, csv, images)
/// live as the user types. Ctrl/Cmd+V pastes a clipboard image into
/// the focused field; Ctrl/Cmd+Enter submits — both handled by
/// [NoteEditorShortcuts]. The editable form body is
/// [NoteEditorFormBody]; the tags autocomplete is [NoteTagsField].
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

  late final NoteEditorShortcuts _shortcuts = NoteEditorShortcuts(
    onSubmit: () => unawaited(_submit()),
    getActiveController: () => _activeController ?? _question,
    getContext: () => context,
  );

  List<TextEditingController> get _optionControllers =>
      [_option1, _option2, _option3, _option4]
          .take(widget.backend.limits.answerOptionCount)
          .toList();

  List<FocusNode> get _optionFocusNodes =>
      _focusNodes.sublist(1, 1 + widget.backend.limits.answerOptionCount);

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

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) =>
      _shortcuts.handleKeyEvent(node, event);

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
    return Focus(
      onKeyEvent: _onKeyEvent,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 600;
          return widget.previewMode
              ? NoteEditorPreview(
                  questionController: _question,
                  optionControllers: _optionControllers,
                  explanationController: _explanation,
                  tagsController: _tags,
                  answer: _answer,
                )
              : NoteEditorFormBody(
                  questionController: _question,
                  questionFocusNode: _focusNodes[0],
                  optionControllers: _optionControllers,
                  optionFocusNodes: _optionFocusNodes,
                  explanationController: _explanation,
                  explanationFocusNode: _focusNodes[5],
                  tagsController: _tags,
                  tagsFocusNode: _focusNodes[6],
                  allTags: _allTags,
                  answer: _answer,
                  onAnswerChanged: (i) => setState(() => _answer = i),
                  errors: _errors,
                  generalError: _generalError,
                  submitting: _submitting,
                  limits: widget.backend.limits,
                  isEditMode: widget.note != null,
                  wide: wide,
                  onSubmit: _submit,
                  onCancel: () => Navigator.of(context).pop(),
                );
        },
      ),
    );
  }
}
