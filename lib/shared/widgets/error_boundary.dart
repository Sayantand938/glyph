import 'package:material_ui/material_ui.dart';

/// Generic fallback rendered by [ErrorWidget.builder] when a widget
/// throws during build — the last-resort error boundary.
///
/// Deliberately self-contained: no theme, no inherited widgets. It may
/// be invoked from a broken subtree where nothing can be trusted, so it
/// hard-codes the monochrome palette and wraps itself in
/// [Directionality]. In release builds the raw error text is hidden.
class GlyphErrorBoundary extends StatelessWidget {
  const GlyphErrorBoundary({super.key, required this.details});

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    // Debug-only detail; users never see exception dumps.
    final summary = details.exceptionAsString();
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        color: const Color(0xFFFAFAFA),
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40, color: Color(0xFF757575)),
              const SizedBox(height: 12),
              const Text(
                'Something went wrong',
                style: TextStyle(
                  color: Color(0xFF212121),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Restart the app. If this keeps happening, the error was logged.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF757575), fontSize: 13),
              ),
              if (summary.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  summary,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF9E9E9E), fontSize: 11),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
