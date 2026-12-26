import 'package:dart_engine/dart_engine.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'database_provider.dart';
import 'widgets/app_icon.dart';

/// Add/Edit Note full page — MCQ form with question, 4 options, answer, explanation, tags.
/// Navigated from DeckPreviewPage (add mode) or StudyPage (edit mode via 'e' key, add mode via 'a' key).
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

  @override
  void initState() {
    super.initState();
    // Pre-populate fields when editing an existing note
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
    }
    for (var i = 0; i < 4; i++) {
      _optionFocusNodes[i].addListener(() {
        setState(() => _optionFocused[i] = _optionFocusNodes[i].hasFocus);
      });
      _optionControllers[i].addListener(() {
        setState(() {});
      });
    }
    _questionController.addListener(() {
      setState(() {});
    });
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
        _answer >= 1 &&
        _answer <= 4;
  }

  Future<void> _save() async {
    if (!_isValid || _saving) return;
    setState(() => _saving = true);
    setState(() => _saveError = null);
    try {
      final db = await DatabaseProvider.instance;
      final note = widget.note;
      if (note != null) {
        // Edit mode — update existing note
        await db.updateNote(
          note.id,
          question: _questionController.text.trim(),
          option1: _optionControllers[0].text.trim(),
          option2: _optionControllers[1].text.trim(),
          option3: _optionControllers[2].text.trim(),
          option4: _optionControllers[3].text.trim(),
          answer: _answer,
          explanation: _explanationController.text.trim().isEmpty
              ? null
              : _explanationController.text.trim(),
          tags: _tagsController.text.trim().isEmpty
              ? null
              : _tagsController.text.trim(),
        );
      } else {
        // Add mode — create new note
        await db.createNote(
          widget.deck.id,
          question: _questionController.text.trim(),
          option1: _optionControllers[0].text.trim(),
          option2: _optionControllers[1].text.trim(),
          option3: _optionControllers[2].text.trim(),
          option4: _optionControllers[3].text.trim(),
          answer: _answer,
          explanation: _explanationController.text.trim().isEmpty
              ? null
              : _explanationController.text.trim(),
          tags: _tagsController.text.trim().isEmpty
              ? null
              : _tagsController.text.trim(),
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

        // Escape → cancel
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          Navigator.of(context).pop();
          return KeyEventResult.handled;
        }

        // Ctrl+Enter → save
        if ((event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.numpadEnter) &&
            HardwareKeyboard.instance.isControlPressed) {
          _save();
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
                    _buildHeader(),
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

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.zinc800, width: 0.6),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const AppIcon(AppIconName.arrowLeft, size: 20),
            style: IconButton.styleFrom(
              foregroundColor: AppColors.zinc400,
              hoverColor: AppColors.zinc800,
              highlightColor: AppColors.zinc800,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              fixedSize: const Size(44, 44),
              minimumSize: const Size(44, 44),
              maximumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
            ).copyWith(
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.hovered)) return AppColors.white;
                return AppColors.zinc400;
              }),
            ),
            tooltip: 'Back',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.note != null ? 'Edit Note' : 'Add Note',
                  style: AppText.brand,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  widget.deck.name,
                  style: AppText.bodyDim,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Question
              _buildLabel('Question'),
              TextField(
                controller: _questionController,
                autofocus: true,
                maxLines: 3,
                style: AppText.body,
                decoration: const InputDecoration(
                  hintText: 'Enter the question...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),

              // Options
              _buildLabel('Options  (click the number to mark correct)'),
              ...List.generate(4, (i) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildOptionBox(i),
              )),
              const SizedBox(height: 8),

              // Explanation
              _buildLabel('Explanation  (optional)'),
              TextField(
                controller: _explanationController,
                maxLines: 3,
                style: AppText.body,
                decoration: const InputDecoration(
                  hintText: 'Why is this the correct answer?',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),

              // Tags
              _buildLabel('Tags  (optional, comma-separated)'),
              TextField(
                controller: _tagsController,
                style: AppText.body,
                decoration: const InputDecoration(
                  hintText: 'e.g. math, algebra, basics',
                ),
              ),
              const SizedBox(height: 20),

              // Save error
              if (_saveError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _saveError!,
                    style: AppText.body.copyWith(color: AppColors.red600),
                  ),
                ),

              // Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      minimumSize: const Size(0, 44),
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _isValid && !_saving ? _save : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      minimumSize: const Size(0, 44),
                    ),
                    child: Text(
                      _saving
                          ? 'Saving...'
                          : widget.note != null
                              ? 'Save Changes'
                              : 'Save Note',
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

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: AppText.tableHeader),
    );
  }

  /// Option box — wrapper with border, badge button + borderless input inside.
  /// Selected: 2px blue border + blue badge. Unselected: 1px zinc border + gray badge.
  /// Focused: blue border + subtle ring (matches React's focus-within).
  Widget _buildOptionBox(int index) {
    final n = index + 1;
    final isSelected = _answer == n;
    final isFocused = _optionFocused[index];

    Color borderColor;
    double borderWidth;
    if (isSelected) {
      borderColor = AppColors.blue500;
      borderWidth = 2;
    } else if (isFocused) {
      borderColor = AppColors.blue500;
      borderWidth = 1;
    } else {
      borderColor = AppColors.zinc800;
      borderWidth = 1;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.zinc950,
        border: Border.all(color: borderColor, width: borderWidth),
        borderRadius: BorderRadius.circular(8),
        boxShadow: isFocused && !isSelected
            ? [BoxShadow(color: AppColors.blue500.withValues(alpha: 0.3), blurRadius: 4)]
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          // Square badge — click to mark as correct answer
          GestureDetector(
            onTap: () => setState(() => _answer = n),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.blue600 : AppColors.zinc800,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  '$n',
                  style: AppText.body.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? AppColors.white : AppColors.zinc500,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Borderless input
          Expanded(
            child: TextField(
              controller: _optionControllers[index],
              focusNode: _optionFocusNodes[index],
              style: AppText.body,
              decoration: InputDecoration(
                hintText: 'Option $n...',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                hintStyle: AppText.bodyFaint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
