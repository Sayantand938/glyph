import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Shared design tokens — mirrors the React Tailwind classes.
///
/// Color mapping (Tailwind → Flutter):
///   zinc-950 → Color(0xFF09090B)
///   zinc-900 → Color(0xFF18181B)
///   zinc-800 → Color(0xFF27272A)
///   zinc-700 → Color(0xFF3F3F46)
///   zinc-600 → Color(0xFF52525B)
///   zinc-500 → Color(0xFF71717A)
///   zinc-400 → Color(0xFFA1A1AA)
///   blue-500 → Color(0xFF3B82F6)
///   blue-600 → Color(0xFF2563EB)
///   blue-700 → Color(0xFF1D4ED8)
///   red-600  → Color(0xFFDC2626)
abstract final class AppColors {
  static const black = Color(0xFF000000);
  static const zinc950 = Color(0xFF09090B);
  static const zinc900 = Color(0xFF18181B);
  static const zinc800 = Color(0xFF27272A);
  static const zinc700 = Color(0xFF3F3F46);
  static const zinc600 = Color(0xFF52525B);
  static const zinc500 = Color(0xFF71717A);
  static const zinc400 = Color(0xFFA1A1AA);
  static const blue500 = Color(0xFF3B82F6);
  static const blue600 = Color(0xFF2563EB);
  static const blue700 = Color(0xFF1D4ED8);
  static const red600 = Color(0xFFDC2626);
  static const red500 = Color(0xFFEF4444);
  static const red950 = Color(0xFF450A0A);
  static const emerald500 = Color(0xFF10B981);
  static const emerald600 = Color(0xFF059669);
  static const emerald950 = Color(0xFF022C22);
  static const amber400 = Color(0xFFFBBF24);
  static const amber500 = Color(0xFFF59E0B);
  static const white = Color(0xFFFFFFFF);
}

/// Elevated card shadow — mirrors React's `shadow-lg shadow-black/50`.
/// Use on borderless cards for depth against the OLED black background.
abstract final class AppShadow {
  static const elevated = [
    BoxShadow(
      color: Color(0x80000000), // black at 50%
      blurRadius: 15,
      offset: Offset(0, 4),
    ),
  ];
}

/// Shared text styles — all using JetBrains Mono.
abstract final class AppText {
  static TextStyle get base => GoogleFonts.jetBrainsMono();

  static TextStyle get brand => base.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.white,
        letterSpacing: -0.5,
      );

  static TextStyle get modalTitle => base.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.white,
      );

  static TextStyle get body => base.copyWith(
        fontSize: 14,
        color: AppColors.white,
      );

  static TextStyle get bodyMuted => base.copyWith(
        fontSize: 14,
        color: AppColors.zinc400,
      );

  static TextStyle get bodyDim => base.copyWith(
        fontSize: 14,
        color: AppColors.zinc500,
      );

  static TextStyle get bodyFaint => base.copyWith(
        fontSize: 14,
        color: AppColors.zinc600,
      );

  static TextStyle get tableHeader => base.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.zinc500,
        letterSpacing: 1.2,
      );

  static TextStyle get modalSubtitle => base.copyWith(
        fontSize: 14,
        color: AppColors.zinc500,
      );
}

/// Material 3 theme with our design tokens baked in.
///
/// Uses M3 components for behavior (ripple, focus, accessibility)
/// while overriding visuals to match the React/Tailwind design.
ThemeData buildAppTheme() {
  final mono = GoogleFonts.jetBrainsMono();
  final textTheme = TextTheme(
    bodyLarge: mono.copyWith(fontSize: 14, color: AppColors.white),
    bodyMedium: mono.copyWith(fontSize: 14, color: AppColors.white),
    bodySmall: mono.copyWith(fontSize: 12, color: AppColors.zinc400),
    titleLarge: mono.copyWith(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: AppColors.white,
      letterSpacing: -0.5,
    ),
    titleMedium: mono.copyWith(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: AppColors.white,
    ),
    labelLarge: mono.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
    labelMedium: mono.copyWith(fontSize: 12, fontWeight: FontWeight.w500),
    labelSmall: mono.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 1.2,
      color: AppColors.zinc500,
    ),
  ).apply(fontFamily: mono.fontFamily);

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    visualDensity: VisualDensity.standard,
    scaffoldBackgroundColor: AppColors.black,
    fontFamily: mono.fontFamily,
    textTheme: textTheme,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.blue500,
      onPrimary: AppColors.white,
      secondary: AppColors.zinc400,
      onSecondary: AppColors.black,
      surface: AppColors.zinc900,
      onSurface: AppColors.white,
      surfaceContainerHighest: AppColors.zinc800,
      onSurfaceVariant: AppColors.zinc400,
      outline: AppColors.zinc800,
      outlineVariant: AppColors.zinc800,
      error: AppColors.red600,
      onError: AppColors.white,
    ),
    splashFactory: InkSparkle.splashFactory,
    highlightColor: Colors.transparent,

    // ---- InputDecoration (TextField) ----
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.zinc900,
      hintStyle: mono.copyWith(fontSize: 14, color: AppColors.zinc500),
      border: _outlineBorder(AppColors.zinc800),
      enabledBorder: _outlineBorder(AppColors.zinc800),
      focusedBorder: _outlineBorder(AppColors.blue500),
      errorBorder: _outlineBorder(AppColors.red600),
      focusedErrorBorder: _outlineBorder(AppColors.red600),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      isDense: true,
    ),

    // ---- FilledButton ----
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.blue600,
        foregroundColor: AppColors.white,
        disabledBackgroundColor: AppColors.blue600.withValues(alpha: 0.4),
        disabledForegroundColor: AppColors.white.withValues(alpha: 0.6),
        textStyle: mono.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        minimumSize: const Size(0, 48),
      ).copyWith(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return AppColors.blue700;
          }
          if (states.contains(WidgetState.hovered)) {
            return AppColors.blue500;
          }
          return Colors.transparent;
        }),
      ),
    ),

    // ---- TextButton ----
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.zinc400,
        textStyle: mono.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        minimumSize: const Size(0, 48),
      ).copyWith(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return AppColors.zinc800;
          }
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) return AppColors.white;
          return AppColors.zinc400;
        }),
      ),
    ),

    // ---- OutlinedButton ----
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.zinc400,
        textStyle: mono.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: const BorderSide(color: AppColors.zinc800),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        minimumSize: const Size(0, 48),
      ).copyWith(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return AppColors.zinc800;
          }
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) return AppColors.white;
          return AppColors.zinc400;
        }),
      ),
    ),

    // ---- IconButton ----
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.zinc400,
        highlightColor: AppColors.zinc800,
        hoverColor: AppColors.zinc800,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),

    // ---- Dialog ----
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.zinc900,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: mono.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.white,
      ),
      contentTextStyle: mono.copyWith(fontSize: 14, color: AppColors.zinc400),
    ),

    // ---- BottomSheet ----
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.zinc900,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
    ),

    // ---- Divider ----
    dividerTheme: const DividerThemeData(
      color: AppColors.zinc800,
      thickness: 1,
      space: 1,
    ),

    // ---- SnackBar ----
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.zinc800,
      contentTextStyle: mono.copyWith(fontSize: 14, color: AppColors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      behavior: SnackBarBehavior.floating,
    ),

    // ---- Tooltip ----
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.zinc800,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: mono.copyWith(fontSize: 12, color: AppColors.white),
      waitDuration: const Duration(seconds: 2),
    ),
  );
}

OutlineInputBorder _outlineBorder(Color color) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide(color: color),
  );
}
