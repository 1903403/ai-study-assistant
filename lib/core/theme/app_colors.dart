import 'package:material_ui/material_ui.dart';

/// The app's colour palette.
///
/// The four brand colours come straight from the design brief. Everything
/// else (dark-mode surfaces, success/error tints) is derived from them so the
/// whole app feels like one warm, "leather-bound notebook" family.
///
/// Widgets should normally read colours from `Theme.of(context).colorScheme`
/// rather than from this class directly, so that light and dark mode both work.
/// Use [AppColors] only for brand moments (gradients, the logo, illustrations).
abstract final class AppColors {
  // ---------------------------------------------------------------------------
  // Brand palette (from the brief)
  // ---------------------------------------------------------------------------

  /// #6F5849: deep espresso brown. Primary actions, headings, the logo.
  static const espresso = Color(0xFF6F5849);

  /// #A78B71: soft taupe. Secondary elements, borders, muted icons.
  static const taupe = Color(0xFFA78B71);

  /// #E5BF89: warm gold/sand. Highlights, accents, "premium" touches.
  static const gold = Color(0xFFE5BF89);

  /// #F6EBCE: cream parchment. Light-mode background.
  static const cream = Color(0xFFF6EBCE);

  // ---------------------------------------------------------------------------
  // Derived shades (kept close to the brand hues)
  // ---------------------------------------------------------------------------

  /// A darker espresso for pressed states and high-contrast text on cream.
  static const espressoDeep = Color(0xFF4A3A30);

  /// Near-black brown used as the dark-mode background.
  static const night = Color(0xFF1C1612);

  /// Slightly lifted dark surface for cards in dark mode.
  static const nightSurface = Color(0xFF2A211B);

  /// An even lighter cream used for cards sitting on the cream background.
  static const ivory = Color(0xFFFBF5E6);

  /// Muted green / red that sit comfortably next to the warm palette.
  /// Used for quiz feedback (correct / wrong).
  static const success = Color(0xFF5E8C61);
  static const error = Color(0xFFB4533F);

  // ---------------------------------------------------------------------------
  // Gradients
  // ---------------------------------------------------------------------------

  /// Signature gradient for hero areas such as the splash and welcome screens.
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [espressoDeep, espresso, taupe],
  );

  /// Soft gold shimmer used on primary buttons and highlights.
  static const goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF0D3A6), gold, Color(0xFFD4A86A)],
  );
}
