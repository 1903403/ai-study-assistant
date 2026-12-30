import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Builds the light and dark [ThemeData] for the whole app.
///
/// Keeping every visual decision here (colours, corner radii, button shapes,
/// input styles) means individual screens stay small and the look stays
/// consistent. To restyle the app, start in this file.
abstract final class AppTheme {
  /// Standard corner radius for cards, inputs and buttons.
  static const radius = 18.0;

  static ThemeData get light => _build(
    brightness: Brightness.light,
    scheme: const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.espresso,
      onPrimary: AppColors.cream,
      primaryContainer: AppColors.gold,
      onPrimaryContainer: AppColors.espressoDeep,
      secondary: AppColors.taupe,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFEEDFC4),
      onSecondaryContainer: AppColors.espressoDeep,
      tertiary: AppColors.gold,
      onTertiary: AppColors.espressoDeep,
      error: AppColors.error,
      onError: Colors.white,
      surface: AppColors.cream,
      onSurface: AppColors.espressoDeep,
      // Secondary text. Dark enough to look sharp on cream (contrast 6.7:1).
      onSurfaceVariant: Color(0xFF5F4E42),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: AppColors.ivory,
      surfaceContainer: Color(0xFFF3E6C8),
      surfaceContainerHigh: Color(0xFFEEDFBE),
      outline: AppColors.taupe,
      outlineVariant: Color(0xFFE2D2B4),
      shadow: Color(0xFF3B2C22),
    ),
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    scheme: const ColorScheme(
      brightness: Brightness.dark,
      // In dark mode the gold becomes the primary colour: espresso brown
      // would disappear against a dark background.
      primary: AppColors.gold,
      onPrimary: AppColors.night,
      primaryContainer: AppColors.espresso,
      onPrimaryContainer: AppColors.cream,
      secondary: AppColors.taupe,
      onSecondary: AppColors.night,
      secondaryContainer: Color(0xFF3D3128),
      onSecondaryContainer: AppColors.cream,
      tertiary: AppColors.taupe,
      onTertiary: AppColors.night,
      error: Color(0xFFE08A76),
      onError: AppColors.night,
      surface: AppColors.night,
      onSurface: AppColors.cream,
      onSurfaceVariant: Color(0xFFC7B49E),
      surfaceContainerLowest: Color(0xFF15100D),
      surfaceContainerLow: Color(0xFF221A15),
      surfaceContainer: AppColors.nightSurface,
      surfaceContainerHigh: Color(0xFF342922),
      outline: Color(0xFF8A735F),
      outlineVariant: Color(0xFF3F332A),
      shadow: Colors.black,
    ),
  );

  /// Shared builder: both themes use the same shapes and component styles,
  /// only the colours differ.
  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
  }) {
    final textTheme = buildTextTheme(scheme.onSurface);
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: AppFonts.body,
      textTheme: textTheme,

      // Use iOS-style slide transitions on iOS/macOS and a smooth fade-through
      // style elsewhere, so each platform feels native.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),

      // Cupertino widgets (used on iOS) pick up the same brand colours.
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: scheme.primary,
        scaffoldBackgroundColor: scheme.surface,
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: scheme.onSurface,
        titleTextStyle: textTheme.titleLarge,
      ),

      // Primary call-to-action buttons: tall, rounded, confident.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size.fromHeight(56),
          shape: rounded,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size.fromHeight(56),
          shape: rounded,
          side: BorderSide(color: scheme.primary, width: 1.4),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: textTheme.labelLarge,
        ),
      ),

      // Form fields: soft filled boxes with a gold focus ring.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.85),
        ),
        labelStyle: textTheme.bodyLarge?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
      ),

      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius + 4),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        labelStyle: textTheme.labelMedium,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.onSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.surface),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),

      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
      ),
    );
  }
}
