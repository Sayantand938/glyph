import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// App icon names — maps to SVG files in assets/icons/.
/// These are the SAME SVG files used by the React app.
enum AppIconName {
  cube('cube'),
  gear('gear'),
  search('search'),
  plus('plus'),
  inbox('inbox'),
  trash('trash'),
  kebab('kebab'),
  arrowLeft('arrow-left'),
  pencil('pencil'),
  eye('eye'),
  zap('zap'),
  clock('clock'),
  list('list'),
  download('download'),
  upload('upload');

  final String fileName;
  const AppIconName(this.fileName);

  String get assetPath => 'assets/icons/$fileName.svg';
}

/// Renders an SVG icon from assets/icons/ with runtime color tinting.
///
/// **Permanent fix for the SVG tinting problem**:
/// Instead of using ColorFilter on the rasterized image (which caused solid
/// squares due to anti-aliasing issues with BlendMode.srcIn/srcATop), we:
/// 1. Load the SVG file as a string
/// 2. Replace #FFFFFF with the target color in the SVG source
/// 3. Render with SvgPicture.string — native rendering, correct colors,
///    proper anti-aliasing, no blend mode issues.
///
/// SVGs use explicit `fill="none"` + `stroke="#FFFFFF"` on each path
/// (flutter_svg does NOT inherit fill/stroke from root svg to path).
class AppIcon extends StatefulWidget {
  final AppIconName name;
  final double size;
  final Color? color;

  const AppIcon(
    this.name, {
    super.key,
    this.size = 20,
    this.color,
  });

  @override
  State<AppIcon> createState() => _AppIconState();
}

class _AppIconState extends State<AppIcon> {
  /// Cache of final tinted SVG strings, keyed by assetPath:colorHex,
  /// so repeated AppIcon instances don't reload/reprocess the SVG file.
  static final Map<String, String> _cache = {};

  String? _svgString;
  Color? _lastColor;

  @override
  void initState() {
    super.initState();
    // Defer SVG loading to didChangeDependencies — IconTheme.of(context)
    // cannot be called in initState.
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final iconColor = widget.color ?? IconTheme.of(context).color ?? Colors.white;
    // Only reload if color changed or first load
    if (_svgString == null || _lastColor != iconColor) {
      _lastColor = iconColor;
      _loadSvg();
    }
  }

  @override
  void didUpdateWidget(covariant AppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.name != widget.name || oldWidget.color != widget.color) {
      _loadSvg();
    }
  }

  /// Convert a Flutter Color to #RRGGBB hex string.
  static String _colorToHex(Color color) {
    final r = (color.r * 255.0).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final g = (color.g * 255.0).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final b = (color.b * 255.0).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#$r$g$b'.toUpperCase();
  }

  Future<void> _loadSvg() async {
    // Capture bundle before async gap
    final bundle = DefaultAssetBundle.of(context);
    final iconColor = widget.color ?? IconTheme.of(context).color ?? Colors.white;
    _lastColor = iconColor;

    final cacheKey = '${widget.name.assetPath}:${_colorToHex(iconColor)}';
    final cached = _cache[cacheKey];
    if (cached != null) {
      if (mounted) setState(() => _svgString = cached);
      return;
    }

    final String raw;
    try {
      raw = await bundle.loadString(widget.name.assetPath);
    } catch (e) {
      // Missing/empty asset (e.g. stale bundle after an icon was added —
      // needs a FULL restart, not hot restart). Fail gracefully: keep the
      // sized placeholder instead of an unhandled async exception.
      debugPrint('AppIcon: failed to load ${widget.name.assetPath}: $e');
      return;
    }

    // Replace #FFFFFF (and lowercase variant) with the target color.
    // This tints the SVG at the source level — no ColorFilter needed.
    final tinted = raw
        .replaceAll('#FFFFFF', _colorToHex(iconColor))
        .replaceAll('#ffffff', _colorToHex(iconColor));

    _cache[cacheKey] = tinted;
    if (mounted) setState(() => _svgString = tinted);
  }

  @override
  Widget build(BuildContext context) {
    final svg = _svgString;
    if (svg == null) {
      // Placeholder while loading — same size to avoid layout shift
      return SizedBox(width: widget.size, height: widget.size);
    }
    return SvgPicture.string(
      svg,
      width: widget.size,
      height: widget.size,
    );
  }
}
