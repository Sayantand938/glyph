import 'package:dart_engine/dart_engine.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'database_provider.dart';
import 'add_note/add_note_header.dart';
import 'add_note/form_label.dart';
import 'add_note/image_field.dart';
import 'add_note/note_option_box.dart';
import 'media_helper.dart';

/// Add/Edit Note full page — MCQ form with question, 4 options, answer, explanation, tags.
/// When `note` is provided, pre-populates fields and updates via db.updateNote().
/// Press Escape to cancel, Ctrl+Enter to save.
/// Mirrors React's AddNotePage.jsx.
class AddNotePage extends StatefulWidget {
  final Deck deck;
  final Note? note;

  const AddNotePage({super.key, required this.deck, this.note});

  @override
  State<AddNotePage> createState() => _AddNotePageState();
}

class _AddNotePageState extends State<AddNotePage> {
  final _questionController = TextEditingController();
  final _optionControllers = List.generate(4, (_) => TextEditingController());
  final _explanationController = TextEditingController();
  final _tagsController = TextEditingController();
  final _optionFocusNodes = List.generate(4, (_) => FocusNode());
  final _optionFocused = List.generate(4, (_) => false);

  int _answer = 1;
  bool _saving = false;
  String? _saveError;
  String? _imagePath;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    if (note != null) {
      _questionController.text = note.question;
      _optionControllers[0].text = note.option1;
      _optionControllers[1].text = note.option2;
      _optionControllers[2].text = note.option3;
      _optionControllers[3].text = note.option4;
      _explanationController.text = note.explanation ?? '';
      _tagsController.text = note.tags ?? '';
      _answer = note.answer;
      _imagePath = note.imagePath;
    }
    for (var i = 0; i < 4; i++) {
      _optionFocusNodes[i].addListener(() {
        setState(() => _optionFocused[i] = _optionFocusNodes[i].hasFocus);
      });
      _optionControllers[i].addListener(() => setState(() {}));
    }
    _questionController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (final c in _optionControllers) {
      c.dispose();
    }
    _explanationController.dispose();
    _tagsController.dispose();
    for (final f in _optionFocusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  bool get _isValid {
    return _questionController.text.trim().isNotEmpty &&
        _optionControllers.every((c) => c.text.trim().isNotEmpty) &&
        _answer >= 1 && _answer <= 4;
  }

  /// Paste an image from the clipboard — saves the bytes to data/media/
  /// and keeps only the relative path (mirrors React's handlePaste).
  Future<void> _pasteImage() async {
    if (_uploading) return;
    setState(() => _uploading = true);
    try {
      final path = await MediaHelper.saveClipboardImage();
      if (mounted) setState(() => _imagePath = path);
    } catch (e) {
      if (mounted) setState(() => _saveError = 'Failed to save image: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (!_isValid || _saving) return;
    setState(() => _saving = true);
    setState(() => _saveError = null);
    try {
      final db = await DatabaseProvider.instance;
      final note = widget.note;
      final question = _questionController.text.trim();
      final opt1 = _optionControllers[0].text.trim();
      final opt2 = _optionControllers[1].text.trim();
      final opt3 = _optionControllers[2].text.trim();
      final opt4 = _optionControllers[3].text.trim();
      final explanation = _explanationController.text.trim();
      final tags = _tagsController.text.trim();

      if (note != null) {
        await db.updateNote(
          note.id,
          question: question,
          option1: opt1, option2: opt2, option3: opt3, option4: opt4,
          answer: _answer,
          explanation: explanation.isEmpty ? null : explanation,
          tags: tags.isEmpty ? null : tags,
          imagePath: _imagePath,
        );
      } else {
        await db.createNote(
          widget.deck.id,
          question: question,
          option1: opt1, option2: opt2, option3: opt3, option4: opt4,
          answer: _answer,
          explanation: explanation.isEmpty ? null : explanation,
          tags: tags.isEmpty ? null : tags,
          imagePath: _imagePath,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _saveError = 'Failed to save note: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          Navigator.of(context).pop();
          return KeyEventResult.handled;
        }
        if ((event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.numpadEnter) &&
            HardwareKeyboard.instance.isControlPressed) {
          _save();
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.keyV &&
            HardwareKeyboard.instance.isControlPressed) {
          _pasteImage();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 768),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AddNoteHeader(
                      title: widget.note != null ? 'Edit Note' : 'Add Note',
                      deckName: widget.deck.name,
                      onBack: () => Navigator.of(context).pop(),
                    ),
                    Expanded(child: _buildForm()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    final colors = context.themeColors;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FormLabel(text: 'Question'),
              TextField(
                controller: _questionController,
                autofocus: true,
                maxLines: 3,
                style: context.textBody,
                decoration: const InputDecoration(
                  hintText: 'Enter the question...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),
              FormLabel(text: 'Options', hint: '(click the number to mark correct)'),
              ...List.generate(4, (i) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: NoteOptionBox(
                  index: i,
                  controller: _optionControllers[i],
                  focusNode: _optionFocusNodes[i],
                  isSelected: _answer == i + 1,
                  isFocused: _optionFocused[i],
                  onSelect: () => setState(() => _answer = i + 1),
                ),
              )),
              const SizedBox(height: 8),
              FormLabel(text: 'Explanation', hint: '(optional)'),
              TextField(
                controller: _explanationController,
                maxLines: 3,
                style: context.textBody,
                decoration: const InputDecoration(
                  hintText: 'Why is this the correct answer?',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),
              FormLabel(text: 'Tags', hint: '(optional, comma-separated)'),
              TextField(
                controller: _tagsController,
                style: context.textBody,
                decoration: const InputDecoration(
                  hintText: 'e.g. math, algebra, basics',
                ),
              ),
              const SizedBox(height: 20),
              ImageField(
                imagePath: _imagePath,
                uploading: _uploading,
                onPasteImage: _pasteImage,
                onRemove: () => setState(() => _imagePath = null),
              ),
              const SizedBox(height: 20),
              if (_saveError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _saveError!,
                    style: context.textBody.copyWith(color: colors.accentError),
                  ),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: const Text('CANCEL'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _isValid && !_saving ? _save : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: Text(
                      (_saving
                              ? 'Saving...'
                              : widget.note != null ? 'Save Changes' : 'Save Note')
                          .toUpperCase(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
