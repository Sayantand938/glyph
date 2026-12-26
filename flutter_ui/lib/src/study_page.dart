import 'package:dart_engine/dart_engine.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'database_provider.dart';
import 'add_note_page.dart';
import 'widgets/app_icon.dart';
import 'widgets/markdown_text.dart';
import 'widgets/skeletons.dart';

/// Study page — FSRS-6 flashcard study session.
/// Shows one MCQ at a time. Tap an option → instant feedback + auto-rating.
///
/// Keyboard shortcuts:
///   1-4     → select option (before answering)
///   Space   → next card (after answering)
///   e       → edit current note
///   a       → add new note to this deck
///   d       → back to home (deck list)
///   swipe right → next card (touch)
///
/// Mirrors React's StudyPage.jsx.
class StudyPage extends StatefulWidget {
  final Deck deck;
  final String filter; // 'all' | 'new' | 'due'

  const StudyPage({super.key, required this.deck, this.filter = 'all'});

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  final _focusNode = FocusNode();

  DeckStudyStats? _stats;
  Note? _currentCard;
  Note? _nextCard;
  bool _loading = true;
  String? _error;

  // Answer state
  int? _selectedOption;
  ReviewResult? _reviewResult;
  bool _answered = false;

  // Session tracking
  int _reviewedCount = 0;
  DateTime? _cardStartTime;

  // Swipe tracking
  double? _swipeStartX;

  @override
  void initState() {
    super.initState();
    _loadSession();
    // Request focus for keyboard events after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadSession() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = await DatabaseProvider.instance;
      final stats = await db.getDeckStudyStats(widget.deck.id);
      final nextCard = await db.getNextStudyCard(widget.deck.id, widget.filter);
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _currentCard = nextCard;
        _nextCard = null;
        _cardStartTime = DateTime.now();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load study session: $e';
        _loading = false;
      });
    }
  }

  Future<void> _handleOptionClick(int optionIndex) async {
    if (_answered || _currentCard == null) return;

    setState(() {
      _selectedOption = optionIndex;
      _answered = true;
    });

    final duration = _cardStartTime != null
        ? DateTime.now().difference(_cardStartTime!).inMilliseconds
        : null;

    try {
      final db = await DatabaseProvider.instance;
      final result = await db.reviewCard(
        noteId: _currentCard!.id,
        selectedOption: optionIndex,
        reviewDurationMs: duration,
      );
      final nextCard = await db.getNextStudyCard(widget.deck.id, widget.filter);
      final stats = await db.getDeckStudyStats(widget.deck.id);
      if (!mounted) return;
      setState(() {
        _reviewResult = result;
        _reviewedCount++;
        _stats = stats;
        _nextCard = nextCard;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Failed to submit review: $e');
    }
  }

  void _handleNext() {
    if (!_answered) return;
    if (_nextCard != null) {
      setState(() {
        _currentCard = _nextCard;
        _nextCard = null;
        _selectedOption = null;
        _reviewResult = null;
        _answered = false;
        _cardStartTime = DateTime.now();
      });
    } else {
      // Session complete — reload to check for remaining due cards
      setState(() => _currentCard = null);
      _loadSession();
    }
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;

    // Number keys 1-4: select option (only before answering)
    if (!_answered && _currentCard != null) {
      if (event.logicalKey == LogicalKeyboardKey.digit1) {
        _handleOptionClick(1);
        return;
      }
      if (event.logicalKey == LogicalKeyboardKey.digit2) {
        _handleOptionClick(2);
        return;
      }
      if (event.logicalKey == LogicalKeyboardKey.digit3) {
        _handleOptionClick(3);
        return;
      }
      if (event.logicalKey == LogicalKeyboardKey.digit4) {
        _handleOptionClick(4);
        return;
      }
    }

    // Space: next card (after answering)
    if (event.logicalKey == LogicalKeyboardKey.space && _answered) {
      _handleNext();
      return;
    }

    // E: edit current note
    if (event.logicalKey == LogicalKeyboardKey.keyE && _currentCard != null) {
      _handleEditNote();
      return;
    }

    // A: add new note to current deck
    if (event.logicalKey == LogicalKeyboardKey.keyA) {
      _handleAddNote();
      return;
    }

    // D: go back to home (deck list)
    if (event.logicalKey == LogicalKeyboardKey.keyD) {
      _handleGoHome();
      return;
    }
  }

  /// Open the Add Note page for the current deck.
  /// After returning, reload the session.
  Future<void> _handleAddNote() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddNotePage(deck: widget.deck),
      ),
    );
    if (mounted) {
      _focusNode.requestFocus();
      _loadSession();
    }
  }

  /// Pop all the way back to the home screen (deck list).
  void _handleGoHome() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// Open the current card in the Edit Note page.
  /// After returning, reload the session to pick up any changes.
  Future<void> _handleEditNote() async {
    final card = _currentCard;
    if (card == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddNotePage(deck: widget.deck, note: card),
      ),
    );
    // Reload session — the note may have been edited
    if (mounted) {
      _focusNode.requestFocus();
      _loadSession();
    }
  }

  void _handleHorizontalDragEnd(DragEndDetails details) {
    if (!_answered || _swipeStartX == null) return;
    // Fast rightward fling → next card
    if (details.velocity.pixelsPerSecond.dx > 500) {
      _handleNext();
    }
    _swipeStartX = null;
  }

  void _handleHorizontalDragStart(DragStartDetails details) {
    _swipeStartX = details.globalPosition.dx;
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: GestureDetector(
        onHorizontalDragStart: _handleHorizontalDragStart,
        onHorizontalDragEnd: _handleHorizontalDragEnd,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 768),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildBody(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return _buildLoading();
    if (_error != null) return _buildError();
    if (_currentCard == null) return _buildComplete();
    return _buildStudy();
  }

  Widget _buildLoading() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 24),
      child: const StudyCardSkeleton(),
    );
  }

  Widget _buildError() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        Expanded(
          child: Center(
            child: Text(
              _error!,
              style: AppText.body.copyWith(color: AppColors.red500),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComplete() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🎉', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 16),
              Text('Session Complete!', style: AppText.brand),
              const SizedBox(height: 8),
              Text(
                'Reviewed $_reviewedCount card${_reviewedCount != 1 ? 's' : ''}',
                style: AppText.bodyMuted,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.zinc800,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ).copyWith(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.hovered)) {
                      return AppColors.zinc700;
                    }
                    return AppColors.zinc800;
                  }),
                ),
                child: const Text('Back to Deck'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStudy() {
    final card = _currentCard!;
    final options = [card.option1, card.option2, card.option3, card.option4];
    final correctAnswer = _reviewResult?.correctAnswer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        // Tags + Question
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tags above the question
              if (card.tags != null && card.tags!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: card.tags!
                        .split(',')
                        .map((tag) => _TagPill(label: tag.trim()))
                        .toList(),
                  ),
                ),
              MarkdownText(
                data: card.question,
                style: AppText.body.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        // Options
        ...List.generate(4, (i) {
          final idx = i + 1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _OptionButton(
              index: idx,
              label: options[i],
              isSelected: _selectedOption == idx,
              isCorrect: correctAnswer == idx,
              showFeedback: _answered,
              onTap: () => _handleOptionClick(idx),
            ),
          );
        }),
        // Explanation — shown after answering
        if (_answered && _reviewResult?.explanation != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.zinc900,
                borderRadius: BorderRadius.circular(8),
                boxShadow: AppShadow.elevated,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EXPLANATION',
                    style: AppText.bodyFaint.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  MarkdownText(
                    data: _reviewResult!.explanation!,
                    style: AppText.body.copyWith(
                      fontSize: 15,
                      color: AppColors.zinc400,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHeader() {
    final stats = _stats;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.zinc800, width: 0.6),
        ),
      ),
      child: Row(
        children: [
          // Back button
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
          // Deck name
          Expanded(
            child: Text(
              widget.deck.name,
              style: AppText.brand,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Filter badge (New / Due) — hidden for unfiltered sessions
          if (widget.filter != 'all')
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _FilterBadge(filter: widget.filter),
            ),
          // Inline stats: total · new · due
          if (stats != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatItem(
                  value: '${stats.total}',
                  label: 'total',
                  valueColor: AppColors.zinc400,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('·', style: TextStyle(color: AppColors.zinc600)),
                ),
                _StatItem(
                  value: '${stats.newCount}',
                  label: 'new',
                  valueColor: AppColors.blue500,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('·', style: TextStyle(color: AppColors.zinc600)),
                ),
                _StatItem(
                  value: '${stats.dueCount}',
                  label: 'due',
                  valueColor: AppColors.emerald500,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Small badge in the header showing the active study filter ("New" / "Due").
class _FilterBadge extends StatelessWidget {
  final String filter;

  const _FilterBadge({required this.filter});

  @override
  Widget build(BuildContext context) {
    final isNew = filter == 'new';
    final color = isNew ? AppColors.blue500 : AppColors.emerald500;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        isNew ? 'New' : 'Due',
        style: AppText.bodyFaint.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}

/// Small tag pill displayed above the question.
class _TagPill extends StatelessWidget {
  final String label;

  const _TagPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.zinc800.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: AppColors.zinc700.withValues(alpha: 0.5),
        ),
      ),
      child: Text(
        label,
        style: AppText.bodyFaint.copyWith(fontSize: 12, color: AppColors.zinc400),
      ),
    );
  }
}

/// Inline stat item in the header (e.g., "30 total").
class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  final Color valueColor;

  const _StatItem({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: AppText.bodyFaint.copyWith(fontSize: 12),
        children: [
          TextSpan(
            text: value,
            style: TextStyle(
              color: valueColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          TextSpan(text: ' $label'),
        ],
      ),
    );
  }
}

/// A single MCQ option button with feedback states.
class _OptionButton extends StatelessWidget {
  final int index;
  final String label;
  final bool isSelected;
  final bool isCorrect;
  final bool showFeedback;
  final VoidCallback onTap;

  const _OptionButton({
    required this.index,
    required this.label,
    required this.isSelected,
    required this.isCorrect,
    required this.showFeedback,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Determine background color (borderless elevated)
    Color bgColor = AppColors.zinc900;
    List<BoxShadow> shadow = AppShadow.elevated;
    Color badgeBg = AppColors.zinc800;
    Color badgeFg = AppColors.zinc400;
    double opacity = 1.0;

    if (showFeedback) {
      if (isCorrect) {
        bgColor = AppColors.emerald950.withValues(alpha: 0.5);
        shadow = [
          BoxShadow(
            color: AppColors.emerald950.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ];
        badgeBg = AppColors.emerald500;
        badgeFg = AppColors.white;
      } else if (isSelected && !isCorrect) {
        bgColor = AppColors.red950.withValues(alpha: 0.5);
        shadow = [
          BoxShadow(
            color: AppColors.red950.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ];
        badgeBg = AppColors.red500;
        badgeFg = AppColors.white;
      } else {
        opacity = 0.5;
      }
    }

    return Opacity(
      opacity: opacity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: showFeedback ? null : onTap,
          borderRadius: BorderRadius.circular(8),
          hoverColor: showFeedback
              ? Colors.transparent
              : AppColors.white.withValues(alpha: 0.05),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
              boxShadow: shadow,
            ),
            child: Row(
              children: [
                // Number badge
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Center(
                    child: Text(
                      '$index',
                      style: AppText.body.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: badgeFg,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Option label
                Expanded(
                  child: MarkdownText(data: label, style: AppText.body),
                ),
                // Feedback icon
                if (showFeedback && isCorrect)
                  const Text(
                    '✓',
                    style: TextStyle(color: AppColors.emerald500, fontSize: 18),
                  ),
                if (showFeedback && isSelected && !isCorrect)
                  const Text(
                    '✗',
                    style: TextStyle(color: AppColors.red500, fontSize: 18),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
