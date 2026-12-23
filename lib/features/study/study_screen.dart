import 'dart:async';

import 'package:flutter/services.dart'
    show KeyDownEvent, LogicalKeyboardKey;
import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/grid_background.dart';
import '../../ui/components/app_button.dart';
import '../../ui/components/app_icon_button.dart';
import 'widgets/study_prompt.dart';

/// Study session screen — pushed from the deck info "Study now" action.
///
/// The session is a SNAPSHOT: [listDueCards] is called once on entry
/// and the resulting queue is worked through in order. Pressing an
/// option (tap, or keys 1–4) submits the answer — correct grades Pass,
/// wrong grades Fail — then feedback and the explanation show and
/// Next (or Enter) advances. Grading never re-queues a card within
/// the session — the next due date is FSRS's business, not this
/// screen's.
class StudyScreen extends StatefulWidget {
  const StudyScreen({
    super.key,
    required this.backend,
    required this.deck,
  });

  final GlyphBackend backend;
  final Deck deck;

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  List<StudyCard> _queue = [];
  int _index = 0;

  /// Index (0–3) of the picked option for the current card, or null
  /// while it is unanswered.
  int? _selected;
  bool _loading = true;
  bool _grading = false;
  String? _error;
  int _passed = 0;
  int _failed = 0;
  DateTime? _nextDueAt;

  /// Whether the session ever had cards — distinguishes "nothing was
  /// ever due" (all-caught-up) from "the queue ran out" (session
  /// complete), including when suspending empties the queue mid-session.
  bool _hadCards = false;

  bool get _inSession =>
      !_loading && _error == null && _index < _queue.length;
  bool get _finished =>
      !_loading &&
      _error == null &&
      _hadCards &&
      (_queue.isEmpty || _index >= _queue.length);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.backend.listDueCards(widget.deck.id);
      if (!mounted) return;
      setState(() {
        _queue = list.items;
        _nextDueAt = list.nextDueAt;
        _hadCards = list.items.isNotEmpty;
        _loading = false;
      });
    } on ApiFailure catch (f) {
      if (!mounted) return;
      setState(() {
        _error = f.message;
        _loading = false;
      });
    }
  }

  /// Submits option [index] (0–3) as the answer for the current card:
  /// the backend grades it Pass when the pick matches the note's
  /// answer, Fail otherwise. The pick shows immediately; a backend
  /// failure rolls it back with a snackbar.
  Future<void> _answer(int index) async {
    if (_grading || !_inSession || _selected != null) return;
    final studyCard = _queue[_index];
    final correct = studyCard.note.answer == index + 1;
    final grade = correct ? ReviewGrade.pass : ReviewGrade.fail;
    setState(() {
      _selected = index;
      _grading = true;
    });
    try {
      await widget.backend.reviewCard(studyCard.card.id, grade);
    } catch (e) {
      if (!mounted) return;
      // Catch-all, not just ApiFailure: a raw exception crossing the
      // contract (e.g. an unwrapped SqliteException) must still free
      // the screen — a stuck _grading would dead-lock every button.
      final message = e is ApiFailure
          ? e.message
          : 'Could not save the review. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      setState(() {
        _selected = null;
        _grading = false;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (correct) {
        _passed++;
      } else {
        _failed++;
      }
      _grading = false;
    });
  }

  /// Advances to the next card once feedback is showing, clearing the
  /// answered state. On the last card this ends the session.
  void _next() {
    if (_grading || !_inSession || _selected == null) return;
    setState(() {
      _index++;
      _selected = null;
    });
  }

  /// Suspends the current card: it leaves the due list and this
  /// session's queue. The next card slides into the same index.
  Future<void> _suspendCurrent() async {
    if (_grading || !_inSession) return;
    final card = _queue[_index].card;
    setState(() => _grading = true);
    try {
      await widget.backend.setCardSuspended(card.id, true);
    } catch (e) {
      if (!mounted) return;
      final message = e is ApiFailure
          ? e.message
          : 'Could not suspend the card. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      setState(() => _grading = false);
      return;
    }
    if (!mounted) return;
    setState(() {
      _queue.removeAt(_index);
      _selected = null;
      _grading = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Card suspended')),
    );
  }

  /// How many options the backend says exist — read from the
  /// contract, never mirrored. Bounds both the rendered options and
  /// the number keys that may answer.
  int get _optionCount => widget.backend.limits.answerOptionCount;

  /// Keys 1–4 (top row or numpad) answer the current card while it is
  /// unanswered; Enter advances once feedback is showing. Everything
  /// else is left to the framework untouched.
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final digit = _digitOf(key);
    if (digit != null) {
      if (digit <= _optionCount &&
          _inSession &&
          _selected == null &&
          !_grading) {
        unawaited(_answer(digit - 1));
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_inSession && _selected != null && !_grading) _next();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Maps a digit key (top row or numpad) to 1–4, else null.
  static int? _digitOf(LogicalKeyboardKey key) => switch (key) {
    LogicalKeyboardKey.digit1 || LogicalKeyboardKey.numpad1 => 1,
    LogicalKeyboardKey.digit2 || LogicalKeyboardKey.numpad2 => 2,
    LogicalKeyboardKey.digit3 || LogicalKeyboardKey.numpad3 => 3,
    LogicalKeyboardKey.digit4 || LogicalKeyboardKey.numpad4 => 4,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Focus(
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: GridBackground()),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 600;
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 840),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isWide ? 32 : 20,
                          vertical: isWide ? 28 : 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _header(scheme, textTheme, isWide),
                            SizedBox(height: isWide ? 28 : 20),
                            Expanded(child: _body()),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(ColorScheme scheme, TextTheme textTheme, bool isWide) {
    return Row(
      children: [
        // Navigation is never gated on _grading: a slow or failed
        // review must not be able to hold the back button hostage.
        // The async continuations guard with `mounted` instead.
        AppIconButton(
          icon: Icons.arrow_back,
          tooltip: 'Back',
          bordered: false,
          onTap: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            widget.deck.name,
            overflow: TextOverflow.ellipsis,
            style: (isWide
                    ? textTheme.headlineLarge
                    : textTheme.headlineMedium)
                ?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
        ),
        if (_inSession) ...[
          const SizedBox(width: 8),
          Text(
            '${_index + 1}/${_queue.length}',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          // Dimmed while busy, but the tap guard lives in
          // _suspendCurrent itself — no IgnorePointer wrapper.
          Opacity(
            opacity: _grading ? 0.5 : 1,
            child: AppIconButton(
              icon: Icons.pause_circle_outline,
              tooltip: 'Suspend card',
              onTap: _suspendCurrent,
            ),
          ),
        ],
      ],
    );
  }

  /// Local-time formatting for the next-due hint: yyyy-MM-dd HH:mm.
  static String _formatNextDue(DateTime due) {
    final local = due.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ErrorState(
        title: 'Could not load cards',
        message: _error!,
        onRetry: _load,
      );
    }
    if (!_hadCards) {
      final nextDue = _nextDueAt;
      return EmptyState(
        icon: Icons.check_circle_outline,
        title: 'All caught up',
        subtitle: nextDue != null
            ? 'No cards are due right now. Next review: ${_formatNextDue(nextDue)}'
            : 'No cards are waiting for review in this deck.',
        actionLabel: 'Back to deck',
        onAction: () => Navigator.of(context).pop(),
      );
    }
    if (_finished) {
      return EmptyState(
        icon: Icons.flag_outlined,
        title: 'Session complete',
        subtitle: '$_passed passed · $_failed failed',
        actionLabel: 'Back to deck',
        onAction: () => Navigator.of(context).pop(),
      );
    }
    final studyCard = _queue[_index];
    final answered = _selected != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: StudyPrompt(
              studyCard: studyCard,
              optionCount: _optionCount,
              selected: _selected,
              onSelect: _answer,
            ),
          ),
        ),
        if (answered) ...[
          const SizedBox(height: 20),
          AppButton(
            label: _index == _queue.length - 1 ? 'See results' : 'Next',
            onPressed: _grading ? null : _next,
            primary: true,
            height: 56,
            fontWeight: FontWeight.w700,
          ),
        ],
      ],
    );
  }
}
