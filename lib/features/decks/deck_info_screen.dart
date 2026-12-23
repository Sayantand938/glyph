import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/widgets.dart';
import '../../ui/ui.dart';
import '../browse/browse_screen.dart';
import '../notes/note_editor_screen.dart';
import '../study/study_screen.dart';
import 'widgets/widgets.dart';

/// Deck info screen — opened by tapping a deck on home.
///
/// Follows the deck comp: a topbar (back, title), the CARD STATES
/// group, an actions block under its own ACTIONS label (Study now,
/// Add note / Browse cards, Rename / Delete), then the remaining
/// grouped stat cards served by [GlyphBackend.getDeckStats]. The
/// deck's notes are NOT listed here — "Browse cards" pushes the
/// browse screen preset to this deck. Every data action goes through
/// the [GlyphBackend] contract; loading, empty and error states are
/// explicit.
///
/// Topbar, actions block, and stats dashboard live in [widgets/].
class DeckInfoScreen extends StatefulWidget {
  const DeckInfoScreen({super.key, required this.backend, required this.deck});

  final GlyphBackend backend;
  final Deck deck;

  @override
  State<DeckInfoScreen> createState() => _DeckInfoScreenState();
}

class _DeckInfoScreenState extends State<DeckInfoScreen> {
  DeckStatsDetail? _stats;
  bool _loading = true;
  String? _error;

  /// Live deck name — updated by rename so the header, study screen,
  /// and editor routes all see the new name without a rebuild of the
  /// route's widget tree.
  late String _deckName = widget.deck.name;

  Deck get _currentDeck => Deck(
        id: widget.deck.id,
        name: _deckName,
        createdAt: widget.deck.createdAt,
      );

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
      final stats = await widget.backend.getDeckStats(widget.deck.id);
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _loading = false;
      });
    } on ApiFailure catch (f) {
      if (!mounted) return;
      setState(() {
        _error = f.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load deck: $e';
        _loading = false;
      });
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Pushes the note editor in create mode. Pops with the created
  /// [Note] on success (null on cancel/back) — reload so the stats
  /// reflect it immediately.
  Future<void> _openAddNote() async {
    final note = await Navigator.of(context).push<Note>(
      MaterialPageRoute<Note>(
        builder: (_) =>
            NoteEditorScreen(backend: widget.backend, deckId: widget.deck.id),
      ),
    );
    if (note != null && mounted) {
      _snack('Note added');
      await _load();
    }
  }

  /// Pushes the browse screen preset to this deck's notes, so the list
  /// opens scoped to this deck. Reload on return — notes may
  /// have been edited, flagged, or suspended from browse.
  Future<void> _openBrowse() async {
    // DSL filter: deck names with spaces need quotes.
    final query = _deckName.contains(' ')
        ? 'deck:"$_deckName"'
        : 'deck:$_deckName';
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BrowseScreen(backend: widget.backend, initialQuery: query),
      ),
    );
    await _load();
  }

  /// Pushes the study session. When it pops, reload — grading changes
  /// the deck's due counts.
  Future<void> _openStudy() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            StudyScreen(backend: widget.backend, deck: _currentDeck),
      ),
    );
    await _load();
  }

  /// Deck settings: rename through the contract, then reflect the new
  /// name in the header immediately.
  Future<void> _renameDeck() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AppTextInputDialog(
        title: 'Rename deck',
        hint: 'Deck name',
        initialText: _deckName,
        confirmLabel: 'Rename',
      ),
    );
    if (name == null || name.trim() == _deckName) return;
    try {
      final updated = await widget.backend.renameDeck(widget.deck.id, name);
      if (!mounted) return;
      setState(() => _deckName = updated.name);
    } on ApiFailure catch (f) {
      if (mounted) _snack(f.message);
    }
  }

  /// Deck settings: delete after explicit confirmation, then pop back
  /// to home (which reloads its deck list when this route returns).
  Future<void> _deleteDeck() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppConfirmDialog(
        title: 'Delete deck?',
        message: '"$_deckName" and all its notes, cards, and review '
            'history will be permanently deleted.',
        confirmLabel: 'Delete',
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.backend.deleteDeck(widget.deck.id);
    } on ApiFailure catch (f) {
      if (mounted) _snack(f.message);
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AppPageShell(
      builder: (context, isWide) {
        // The topbar keeps the outer padding; the scroll view below
        // spans the full width, so hover lifts and hard shadows paint
        // into the slack instead of clipping at the viewport edge.
        final h = isWide ? 32.0 : 20.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(h, isWide ? 28 : 16, h, 0),
              child: DeckTopbar(
                deckName: _deckName,
                isWide: isWide,
                onBack: () => Navigator.of(context).pop(),
              ),
            ),
            SizedBox(height: isWide ? 28 : 20),
            Expanded(child: _body(isWide, h)),
          ],
        );
      },
    );
  }

  Widget _body(bool isWide, double h) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ErrorState(
        title: 'Could not load deck',
        message: _error!,
        onRetry: _load,
      );
    }

    final actions = DeckActions(
      onStudy: _openStudy,
      onAddNote: _openAddNote,
      onBrowse: _openBrowse,
      onRename: _renameDeck,
      onDelete: _deleteDeck,
    );

    final stats = _stats;
    // The whole page scrolls as one: actions and stat groups share a
    // single scroll view so nothing is squeezed on small screens.
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(h, 2, h, 16),
        child: stats == null
            ? actions
            : DeckStatsDashboard(
                stats: stats,
                windowWidth: MediaQuery.sizeOf(context).width,
                afterFirstGroup: actions,
              ),
      ),
    );
  }
}
