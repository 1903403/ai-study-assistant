import 'package:material_ui/material_ui.dart';

/// Font families bundled in `assets/fonts/` (declared in pubspec.yaml).
///
/// Bundling (instead of downloading at runtime) means text looks right on the
/// very first launch, even offline or on slow mobile data.
abstract final class AppFonts {
  /// Elegant serif for headings: gives the "expensive" editorial feel.
  static const display = 'Fraunces';

  /// Clean, highly readable sans-serif for body text, buttons and forms.
  static const body = 'PlusJakartaSans';
}

/// Builds the app's [TextTheme].
///
/// Material 3 has 15 text styles grouped as display / headline / title /
/// body / label. Large styles use the serif; everything a student reads at
/// length uses the sans-serif.
TextTheme buildTextTheme(Color textColor) {
  // Small helper so every style shares the same colour and family logic.
  TextStyle serif(double size, FontWeight weight, {double height = 1.15}) =>
      TextStyle(
        fontFamily: AppFonts.display,
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: textColor,
        letterSpacing: -0.5,
      );

  TextStyle sans(double size, FontWeight weight, {double height = 1.45}) =>
      TextStyle(
        fontFamily: AppFonts.body,
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: textColor,
      );

  return TextTheme(
    // Big hero text: splash, welcome, quiz score.
    displayLarge: serif(52, FontWeight.w600),
    displayMedium: serif(42, FontWeight.w600),
    displaySmall: serif(34, FontWeight.w600),
    // Screen titles.
    headlineLarge: serif(30, FontWeight.w600),
    headlineMedium: serif(26, FontWeight.w600),
    headlineSmall: serif(22, FontWeight.w600),
    // Card titles, app bar titles.
    titleLarge: sans(19, FontWeight.w700, height: 1.3),
    titleMedium: sans(16, FontWeight.w600, height: 1.3),
    titleSmall: sans(14, FontWeight.w600, height: 1.3),
    // Paragraphs: chat messages, summaries, explanations.
    // Medium (500), not Regular: thin strokes look soft on phone screens.
    bodyLarge: sans(16, FontWeight.w500),
    bodyMedium: sans(14, FontWeight.w500),
    bodySmall: sans(12.5, FontWeight.w500),
    // Buttons, chips, captions.
    labelLarge: sans(15, FontWeight.w600, height: 1.2),
    labelMedium: sans(13, FontWeight.w600, height: 1.2),
    labelSmall: sans(11.5, FontWeight.w600, height: 1.2),
  );
}
