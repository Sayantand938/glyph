import 'dart:math' as math;

import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/grid_background.dart';
import '../../ui/components/app_icon_button.dart';
import 'widgets/grade_buttons.dart';
import 'widgets/study_prompt.dart';

/// Study session screen — pushed from the deck info "Study now" action.
///
/// The session is a SNAPSHOT: [listDueCards] is called once on entry
/// and the resulting queue is worked through in order. Grading never
/// re-queues a card within the session — the next due date is FSRS's
/// business, not this screen's. Pass/Fail are the only grades; the
/// answer is self-graded after revealing.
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
  bool _revealed = false;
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

  /// Suspends the current card: it leaves the due list and this
  /// session's queue. The next card slides into the same index.
  Future<void> _suspendCurrent() async {
    if (_grading || !_inSession) return;
    final card = _queue[_index].card;
    setState(() => _grading = true);
    try {
      await widget.backend.setCardSuspended(card.id, true);
    } on ApiFailure catch (f) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      );
      setState(() => _grading = false);
      return;
    }
    if (!mounted) return;
    setState(() {
      _queue.removeAt(_index);
      _revealed = false;
      _grading = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Card suspended')),
    );
  }

  Future<void> _grade(ReviewGrade grade) async {
    final card = _queue[_index].card;
    setState(() => _grading = true);
    try {
      await widget.backend.reviewCard(card.id, grade);
    } on ApiFailure catch (f) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      );
      setState(() => _grading = false);
      return;
    }
    if (!mounted) return;
    setState(() {
      if (grade == ReviewGrade.pass) {
        _passed++;
      } else {
        _failed++;
      }
      _index++;
      _revealed = false;
      _grading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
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
    );
  }

  Widget _header(ColorScheme scheme, TextTheme textTheme, bool isWide) {
    return Row(
      children: [
        IgnorePointer(
          ignoring: _grading,
          child: Opacity(
            opacity: _grading ? 0.5 : 1,
            child: AppIconButton(
              icon: Icons.arrow_back,
              tooltip: 'Back',
              bordered: false,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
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
          IgnorePointer(
            ignoring: _grading,
            child: Opacity(
              opacity: _grading ? 0.5 : 1,
              child: AppIconButton(
                icon: Icons.pause_circle_outline,
                tooltip: 'Suspend card',
                onTap: _suspendCurrent,
              ),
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
    // Card-flip reveal: the prompt face rotates away around the
    // vertical axis and the revealed face rotates in. Keyed by the
    // revealed flag so AnimatedSwitcher runs the transition on every
    // reveal (and resets instantly when the next card loads).
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: _flipTransition,
      child: Column(
        key: ValueKey<bool>(_revealed),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: StudyPrompt(
                studyCard: studyCard,
                revealed: _revealed,
                onReveal: () => setState(() => _revealed = true),
              ),
            ),
          ),
          if (_revealed) ...[
            const SizedBox(height: 20),
            GradeButtons(
              onGrade: _grade,
              enabled: !_grading,
            ),
          ],
        ],
      ),
    );
  }

  /// Y-axis flip: the child rotates in from edge-on (90°) with a hint
  /// of perspective. At the extremes the child is hidden so the two
  /// faces never show mirrored through each other mid-flip.
  static Widget _flipTransition(Widget child, Animation<double> animation) {
    final rotate = Tween(begin: math.pi / 2, end: 0.0).animate(
      CurvedAnimation(parent: animation, curve: Curves.easeOut),
    );
    return AnimatedBuilder(
      animation: rotate,
      child: child,
      builder: (context, child) {
        final angle = rotate.value;
        if (angle.abs() >= math.pi / 2 - 0.01) {
          return const SizedBox.shrink();
        }
        return Transform(
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0008)
            ..rotateY(angle),
          alignment: Alignment.center,
          child: child,
        );
      },
    );
  }

}
