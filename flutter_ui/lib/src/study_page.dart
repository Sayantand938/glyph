import 'package:dart_engine/dart_engine.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'database_provider.dart';
import 'add_note_page.dart';
import 'widgets/skeletons.dart';
import 'study/study_header.dart';
import 'study/study_views.dart';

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

  int? _selectedOption;
  ReviewResult? _reviewResult;
  bool _answered = false;

  int _reviewedCount = 0;
  DateTime? _cardStartTime;
  double? _swipeStartX;
  double? _swipeCurrentX;

  @override
  void initState() {
    super.initState();
    _loadSession();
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
      setState(() => _currentCard = null);
      _loadSession();
    }
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;

    if (!_answered && _currentCard != null) {
      if (event.logicalKey == LogicalKeyboardKey.digit1) { _handleOptionClick(1); return; }
      if (event.logicalKey == LogicalKeyboardKey.digit2) { _handleOptionClick(2); return; }
      if (event.logicalKey == LogicalKeyboardKey.digit3) { _handleOptionClick(3); return; }
      if (event.logicalKey == LogicalKeyboardKey.digit4) { _handleOptionClick(4); return; }
    }

    if (event.logicalKey == LogicalKeyboardKey.space && _answered) { _handleNext(); return; }
    if (event.logicalKey == LogicalKeyboardKey.keyE && _currentCard != null) { _handleEditNote(); return; }
    if (event.logicalKey == LogicalKeyboardKey.keyA) { _handleAddNote(); return; }
    if (event.logicalKey == LogicalKeyboardKey.keyD) { _handleGoHome(); return; }
  }

  Future<void> _handleAddNote() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AddNotePage(deck: widget.deck)),
    );
    if (mounted) {
      _focusNode.requestFocus();
      _loadSession();
    }
  }

  void _handleGoHome() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _handleEditNote() async {
    final card = _currentCard;
    if (card == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AddNotePage(deck: widget.deck, note: card)),
    );
    if (mounted) {
      _focusNode.requestFocus();
      _loadSession();
    }
  }

  void _handleHorizontalDragEnd(DragEndDetails details) {
    if (!_answered || _swipeStartX == null) return;
    // Swipe RIGHT → next card. Use both drag distance and velocity
    // for reliable detection (velocity alone can be inconsistent).
    final deltaX = (_swipeCurrentX ?? _swipeStartX!) - _swipeStartX!;
    final velocityX = details.velocity.pixelsPerSecond.dx;
    // Swipe right: positive delta (finger moved right) with sufficient
    // distance (>80px) or fast velocity (>300 px/s)
    if (deltaX > 80 || (deltaX > 40 && velocityX > 300)) {
      _handleNext();
    }
    _swipeStartX = null;
    _swipeCurrentX = null;
  }

  void _handleHorizontalDragStart(DragStartDetails details) {
    _swipeStartX = details.globalPosition.dx;
    _swipeCurrentX = details.globalPosition.dx;
  }

  void _handleHorizontalDragUpdate(DragUpdateDetails details) {
    _swipeCurrentX = details.globalPosition.dx;
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: GestureDetector(
        onHorizontalDragStart: _handleHorizontalDragStart,
        onHorizontalDragUpdate: _handleHorizontalDragUpdate,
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
    if (_loading) {
      return const SingleChildScrollView(
        padding: EdgeInsets.only(top: 24),
        child: StudyCardSkeleton(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudyHeader(
          deckName: widget.deck.name,
          stats: _stats,
          onBack: () => Navigator.of(context).pop(),
        ),
        Expanded(child: _buildContent()),
      ],
    );
  }

  Widget _buildContent() {
    if (_error != null) return StudyErrorView(error: _error!);
    if (_currentCard == null) {
      return StudyCompleteView(
        reviewedCount: _reviewedCount,
        onBack: () => Navigator.of(context).pop(),
      );
    }
    return SingleChildScrollView(
      child: StudyCardView(
        card: _currentCard!,
        filter: widget.filter,
        selectedOption: _selectedOption,
        reviewResult: _reviewResult,
        answered: _answered,
        onOptionClick: _handleOptionClick,
      ),
    );
  }
}
