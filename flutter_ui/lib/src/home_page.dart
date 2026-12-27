import 'dart:async';

import 'package:dart_engine/dart_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'database_provider.dart';
import 'add_deck_sheet.dart';
import 'deck_preview_page.dart';
import 'settings_dialog.dart';
import 'widgets/header.dart';
import 'widgets/search_bar.dart';
import 'widgets/add_button.dart';
import 'widgets/deck_table.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchController = TextEditingController();
  String _query = '';
  GlyphDatabase? _db;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _initDb();
  }

  Future<void> _initDb() async {
    final db = await DatabaseProvider.instance;
    if (mounted) setState(() => _db = db);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _query = value);
    });
  }

  void _openDeck(Deck deck) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DeckPreviewPage(deck: deck)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = _db;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 768),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppHeader(
                        onSettingsClick: () => showSettingsDialog(context)),
                    _buildSearchRow(),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: db == null
                          ? const Center(
                              child: CircularProgressIndicator(),
                            )
                          : StreamBuilder<List<DeckWithCount>>(
                              stream: db.watchDecksWithNoteCounts(),
                              builder: (context, snapshot) {
                                var decks = snapshot.data ?? [];
                                if (_query.isNotEmpty) {
                                  final q = _query.toLowerCase();
                                  decks = decks
                                      .where((d) => d.deck.name
                                          .toLowerCase()
                                          .contains(q))
                                      .toList();
                                }
                                return DeckTable(
                                  decks: decks,
                                  loading: !snapshot.hasData,
                                  query: _query,
                                  onDeckClick: (d) => _openDeck(d.deck),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      // IntrinsicHeight gives the Row a bounded height (this row lives
      // inside a SingleChildScrollView, where plain
      // CrossAxisAlignment.stretch forced an infinite height and broke
      // layout). Stretch then makes the AddButton match the TextField.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AppSearchBar(
                controller: _searchController,
                onChanged: _onSearchChanged,
              ),
            ),
            const SizedBox(width: 12),
            AddButton(
              onPressed: () => showAddDeckSheet(context),
            ),
          ],
        ),
      ),
    );
  }
}
