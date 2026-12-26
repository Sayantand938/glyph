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
  zap('zap'),
  clock('clock'),
  list('list'),
  download('download'),
  upload('upload');

  final String fileName;
  const AppIconName(this.fileName);

  String get assetPath => 'assets/icons/$fileName.svg';
}

/// Renders an SVG icon from assets/icons/.
///
/// Uses the same SVG files as the React app (shared/icons/*.svg)
/// for pixel-identical rendering across platforms.
///
/// SVGs use explicit `fill="none"` + `stroke="#FFFFFF"` on each path
/// (flutter_svg does NOT inherit fill/stroke from root svg to path).
/// The [color] parameter is applied via ColorFilter to tint the icon.
class AppIcon extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final iconColor = color ?? IconTheme.of(context).color ?? Colors.white;

    return SvgPicture.asset(
      name.assetPath,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
    );
  }
}
