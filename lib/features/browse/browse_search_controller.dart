import 'dart:async';

import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

/// Manages the browse screen's search state: the query controller,
/// debounced reloads, and out-of-order response discarding.
///
/// The screen owns the results list and selection state; this class
/// owns everything about *running* the search — when to fire, how to
/// sequence concurrent requests, and how to surface errors.
class BrowseSearchController {
  BrowseSearchController({
    required this.backend,
    required this.initialQuery,
    required this.onResults,
    required this.onError,
  }) {
    search = TextEditingController(text: initialQuery);
  }

  final GlyphBackend backend;
  final String initialQuery;

  /// Called with the latest result set when a search completes.
  final ValueChanged<List<BrowseNote>> onResults;

  /// Called with a user-displayable message when a search fails.
  final ValueChanged<String> onError;

  late final TextEditingController search;

  Timer? _debounce;
  int _requestSeq = 0;
  bool _disposed = false;

  /// Schedules a debounced reload — call on every keystroke.
  void onQueryChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), load);
  }

  /// Runs the search immediately, cancelling any pending debounce.
  /// Call on Enter / keyboard search key.
  void submit() {
    _debounce?.cancel();
    load();
  }

  /// Executes the current query against the backend. Responses that
  /// arrive out of order are discarded — only the latest query's
  /// result reaches the UI.
  Future<void> load() async {
    final seq = ++_requestSeq;
    try {
      final list = await backend.searchNotes(search.text);
      if (_disposed || seq != _requestSeq) return;
      onResults(list.items);
    } on ApiFailure catch (f) {
      if (_disposed || seq != _requestSeq) return;
      onError(f.message);
    } catch (e) {
      if (_disposed || seq != _requestSeq) return;
      onError('Could not search notes: $e');
    }
  }

  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    search.dispose();
  }
}
