import 'dart:async';

import 'package:glyph_core/glyph_core.dart';
import 'package:material_ui/material_ui.dart';

import 'features/home/home_page.dart';
import 'shared/media/media_scope.dart';
import 'shared/media/media_store.dart';
import 'shared/widgets/error_state.dart';
import 'shared/widgets/grid_background.dart';
import 'theme/glyph_theme.dart';

/// Builds the backend. Injected so tests can substitute a fake or a
/// failing opener; production passes the Drift composition root.
typedef BackendOpener = Future<GlyphBackend> Function();

/// Bootstrap: opens the backend before the app runs, and survives
/// open failure with a retry screen instead of a red screen of death.
///
/// Drift opens the SQLite file lazily, so some failures only surface on
/// first query — those are handled per-screen as [ApiFailure]s. This
/// gate catches failures that happen while opening (bad path, corrupt
/// header, permission denied).
class GlyphBootstrapApp extends StatefulWidget {
  const GlyphBootstrapApp({
    super.key,
    required this.openBackend,
    required this.mediaStore,
  });

  final BackendOpener openBackend;

  /// The app's media store — injected into the tree via [MediaScope]
  /// once the backend is open, and used for orphan cleanup at startup.
  final MediaStore mediaStore;

  @override
  State<GlyphBootstrapApp> createState() => _GlyphBootstrapAppState();
}

class _GlyphBootstrapAppState extends State<GlyphBootstrapApp> {
  GlyphBackend? _backend;
  String? _error;
  bool _opening = true;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _backend?.close();
    super.dispose();
  }

  Future<void> _open() async {
    setState(() {
      _opening = true;
      _error = null;
    });
    try {
      final backend = await widget.openBackend();
      if (!mounted) {
        backend.close();
        return;
      }
      setState(() {
        _backend = backend;
        _opening = false;
      });
      unawaited(_cleanupOrphanMedia(backend));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not open the database: $e';
        _opening = false;
      });
    }
  }

  /// Startup hygiene: delete media files no note references anymore
  /// (e.g. images from notes that were deleted or edited). Failures
  /// are logged, never fatal — cleanup must not block the app.
  Future<void> _cleanupOrphanMedia(GlyphBackend backend) async {
    try {
      final notes = await backend.searchNotes('');
      final refs = <String>{};
      for (final browse in notes.items) {
        final n = browse.note;
        for (final field in [
          n.question,
          n.option1,
          n.option2,
          n.option3,
          n.option4,
          n.explanation,
          n.tags,
        ]) {
          refs.addAll(extractMediaRefs(field));
        }
      }
      final deleted = await widget.mediaStore.cleanupOrphans(refs);
      if (deleted > 0) {
        debugPrint('[media] cleaned up $deleted orphaned file(s)');
      }
    } catch (e) {
      debugPrint('[media] orphan cleanup failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final backend = _backend;
    if (_opening) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildGlyphTheme(Brightness.light),
        darkTheme: buildGlyphTheme(Brightness.dark),
        home: const _BootstrapScaffold(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (backend == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildGlyphTheme(Brightness.light),
        darkTheme: buildGlyphTheme(Brightness.dark),
        home: _BootstrapScaffold(
          child: ErrorState(
            title: 'Could not open Glyph',
            message: _error ?? 'Unknown error',
            onRetry: _open,
          ),
        ),
      );
    }
    return MediaScope(
      store: widget.mediaStore,
      child: GlyphApp(backend: backend),
    );
  }
}

/// Shared chrome for the bootstrap loading/error screens: grid
/// background plus safe area, matching every other screen.
class _BootstrapScaffold extends StatelessWidget {
  const _BootstrapScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GridBackground()),
          SafeArea(child: child),
        ],
      ),
    );
  }
}

class GlyphApp extends StatefulWidget {
  const GlyphApp({super.key, required this.backend});

  /// The backend contract — the only backend surface the UI imports.
  final GlyphBackend backend;

  @override
  State<GlyphApp> createState() => _GlyphAppState();
}

class _GlyphAppState extends State<GlyphApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Glyph',
      debugShowCheckedModeBanner: false,
      theme: buildGlyphTheme(Brightness.light),
      darkTheme: buildGlyphTheme(Brightness.dark),
      themeMode: _themeMode,
      // No scrollbar thumbs anywhere: the overlay thumb clashed with
      // the card borders. Scrolling stays on wheel, drag, and keys.
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        scrollbars: false,
      ),
      // Single home route — browsing happens through each deck's info
      // screen ("Browse cards"), not a tab bar.
      home: GlyphHomePage(
        backend: widget.backend,
        themeMode: _themeMode,
        onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
      ),
    );
  }
}
