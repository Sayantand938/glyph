import 'package:material_ui/material_ui.dart';

import 'grid_background.dart';

/// The standard page shell every feature screen uses: dot-grid
/// background, safe area, responsive horizontal centering with a max
/// content width, and wide/narrow padding.
///
/// [builder] receives the current [BuildContext] and whether the
/// layout is "wide" (at or above [wideBreakpoint]) so screens can
/// adjust text scales and spacing without re-deriving the breakpoint.
///
/// This replaces the hand-rolled
/// `Scaffold → Stack → GridBackground → SafeArea → LayoutBuilder →
/// Center → ConstrainedBox → Padding` chain that every screen used to
/// repeat.
class AppPageShell extends StatelessWidget {
  const AppPageShell({
    super.key,
    required this.builder,
    this.maxWidth = 840,
    this.wideBreakpoint = 600,
    this.wideHorizontalPadding = 32,
    this.narrowHorizontalPadding = 20,
    this.wideVerticalPadding = 28,
    this.narrowVerticalPadding = 16,
    this.background,
  });

  /// Builds the page content. Receives the context and whether the
  /// current width qualifies as "wide".
  final Widget Function(BuildContext context, bool isWide) builder;

  /// Maximum content width in logical pixels. Content is centered
  /// when the window is wider than this.
  final double maxWidth;

  /// Width at or above which the layout is considered "wide".
  final double wideBreakpoint;

  final double wideHorizontalPadding;
  final double narrowHorizontalPadding;
  final double wideVerticalPadding;
  final double narrowVerticalPadding;

  /// The background widget painted behind the content. Defaults to
  /// the [GridBackground] dot grid.
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: background ?? const GridBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= wideBreakpoint;
                return Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide
                            ? wideHorizontalPadding
                            : narrowHorizontalPadding,
                        vertical: isWide
                            ? wideVerticalPadding
                            : narrowVerticalPadding,
                      ),
                      child: builder(context, isWide),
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
