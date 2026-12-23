import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/grid_background.dart';
import '../../ui/tokens.dart';
import '../decks/add_deck.dart';
import '../decks/deck_info_screen.dart';
import 'widgets/deck_grid.dart';
import 'widgets/deck_search_bar.dart';
import 'widgets/home_header.dart';

/// Home screen: brand header, search + add, and the deck grid.
/// Responsive — wide layouts get a centered column with an inline add
/// button; compact layouts get the full width and a FAB.
class GlyphHomePage extends StatefulWidget {
  const GlyphHomePage({
    super.key,
    required this.backend,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final GlyphBackend backend;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<GlyphHomePage> createState() => _GlyphHomePageState();
}

class _GlyphHomePageState extends State<GlyphHomePage> {
  List<DeckSummary> _decks = [];
  bool _loadingDecks = true;
  String? _decksError;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadDecks();
  }

  Future<void> _loadDecks() async {
    debugPrint('[home] _loadDecks: start');
    try {
      final list = await widget.backend.listDecks().timeout(
        const Duration(seconds: 10),
      );
      debugPrint('[home] _loadDecks: got ${list.items.length} decks');
      if (!mounted) return;
      setState(() {
        _decks = list.items;
        _loadingDecks = false;
        _decksError = null;
      });
    } on ApiFailure catch (e) {
      debugPrint('[home] _loadDecks: ApiFailure ${e.message}');
      if (!mounted) return;
      setState(() {
        _loadingDecks = false;
        _decksError = e.message;
      });
    } catch (e) {
      // Any other failure (timeout, drift isolate error, ...) must still
      // leave the loading state — never spin forever.
      debugPrint('[home] _loadDecks: unexpected error: $e');
      if (!mounted) return;
      setState(() {
        _loadingDecks = false;
        _decksError = 'Could not load decks: $e';
      });
    }
  }

  /// After the add-deck surface closes, reload so a created deck
  /// appears in the grid immediately.
  Future<void> _openAddDeck() async {
    await showAddDeck(context, widget.backend);
    await _loadDecks();
  }

  Future<void> _openDeck(DeckSummary summary) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            DeckInfoScreen(backend: widget.backend, deck: summary.deck),
      ),
    );
    await _loadDecks();
  }

  /// Decks matching the search query (case-insensitive name
  /// substring). The full list when the query is empty.
  List<DeckSummary> get _visibleDecks {
    if (_query.isEmpty) return _decks;
    final q = _query.toLowerCase();
    return _decks.where((d) => d.deck.name.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GridBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Material window size classes: compact (phones) vs
                // medium/expanded (tablets, desktops, web windows).
                final isWide = constraints.maxWidth >= 600;

                return Center(
                  child: ConstrainedBox(
                    // On wide screens keep the content in a readable centered
                    // column instead of stretching edge to edge.
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 32 : 20,
                        vertical: isWide ? 28 : 16,
                      ),
                      child: Stack(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              HomeHeader(
                                backend: widget.backend,
                                isWide: isWide,
                                themeMode: widget.themeMode,
                                onThemeModeChanged: widget.onThemeModeChanged,
                              ),
                              SizedBox(height: isWide ? 28 : 20),
                              DeckSearchBar(
                                isWide: isWide,
                                onAdd: _openAddDeck,
                                onChanged: (q) => setState(() => _query = q),
                              ),
                              SizedBox(height: isWide ? 28 : 20),
                              // Deck grid — live data from the backend,
                              // filtered client-side by the search query.
                              Expanded(
                                child: DeckGrid(
                                  decks: _visibleDecks,
                                  query: _query,
                                  loading: _loadingDecks,
                                  error: _decksError,
                                  onDeckTap: _openDeck,
                                  onRetry: _loadDecks,
                                  onAddDeck: _openAddDeck,
                                ),
                              ),
                            ],
                          ),
                          if (!isWide)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  // The FAB fills with primary (ink):
                                  // gray-tone shadow so it doesn't
                                  // merge into the fill.
                                  boxShadow: hardShadowGray(scheme),
                                ),
                                child: FloatingActionButton(
                                  onPressed: _openAddDeck,
                                  tooltip: 'Add',
                                  elevation: 0,
                                  focusElevation: 0,
                                  hoverElevation: 0,
                                  highlightElevation: 0,
                                  backgroundColor: scheme.primary,
                                  foregroundColor: scheme.onPrimary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Icon(Icons.add),
                                ),
                              ),
                            ),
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
}
