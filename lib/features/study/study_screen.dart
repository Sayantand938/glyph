import 'dart:async';

import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/widgets.dart';
import '../../ui/ui.dart';
import 'widgets/widgets.dart';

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

  StudyKeyHandler get _keyHandler => StudyKeyHandler(
        optionCount: _optionCount,
        inSession: _inSession,
        hasSelection: _selected != null,
        grading: _grading,
        onAnswer: (i) => unawaited(_answer(i)),
        onNext: _next,
      );

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) =>
      _keyHandler.handle(node, event);

  void _pop() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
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
                            StudyHeader(
                              deckName: widget.deck.name,
                              isWide: isWide,
                              inSession: _inSession,
                              grading: _grading,
                              progressLabel:
                                  _inSession ? '${_index + 1}/${_queue.length}' : null,
                              onBack: _pop,
                              onSuspend: _suspendCurrent,
                            ),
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
      return StudyAllCaughtUp(nextDueAt: _nextDueAt, onBack: _pop);
    }
    if (_finished) {
      return StudySessionComplete(
        passed: _passed,
        failed: _failed,
        onBack: _pop,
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
