import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Helpers for making the app feel native on each platform.
///
/// On iOS/macOS we use Cupertino icons and indicators; everywhere else
/// (Android, web) we use Material ones. Screens call these helpers instead of
/// checking the platform themselves.

/// True when the app should look like iOS.
///
/// We read the platform from the theme (not `dart:io`) because `dart:io`
/// doesn't exist on the web, and because tests can override the theme's
/// platform to check both looks.
bool isCupertino(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// A platform-appropriate icon set. Add icons here as screens need them.
abstract final class AppIcons {
  static IconData home(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.house : Icons.home_outlined;
  static IconData homeFilled(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.house_fill : Icons.home_rounded;

  static IconData chat(BuildContext c) => isCupertino(c)
      ? CupertinoIcons.chat_bubble_2
      : Icons.chat_bubble_outline_rounded;
  static IconData chatFilled(BuildContext c) => isCupertino(c)
      ? CupertinoIcons.chat_bubble_2_fill
      : Icons.chat_bubble_rounded;

  static IconData library(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.book : Icons.menu_book_outlined;
  static IconData libraryFilled(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.book_fill : Icons.menu_book_rounded;

  static IconData quiz(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.lightbulb : Icons.lightbulb_outline;
  static IconData quizFilled(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.lightbulb_fill : Icons.lightbulb_rounded;

  static IconData profile(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.person : Icons.person_outline_rounded;
  static IconData profileFilled(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.person_fill : Icons.person_rounded;

  static IconData summarise(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.doc_text : Icons.summarize_outlined;
  static IconData solve(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.function : Icons.functions_rounded;
  static IconData camera(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.camera : Icons.photo_camera_outlined;
  static IconData flame(BuildContext c) => isCupertino(c)
      ? CupertinoIcons.flame_fill
      : Icons.local_fire_department_rounded;
  static IconData arrowRight(BuildContext c) => isCupertino(c)
      ? CupertinoIcons.chevron_right
      : Icons.arrow_forward_rounded;
  static IconData back(BuildContext c) =>
      isCupertino(c) ? CupertinoIcons.back : Icons.arrow_back_rounded;
}

/// A spinner that matches the platform: the iOS "activity indicator" on
/// Apple devices, a Material circular indicator elsewhere.
class AdaptiveSpinner extends StatelessWidget {
  const AdaptiveSpinner({super.key, this.color, this.size = 22});

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    if (isCupertino(context)) {
      return CupertinoActivityIndicator(color: c, radius: size / 2);
    }
    return SizedBox.square(
      dimension: size,
      child: CircularProgressIndicator(strokeWidth: 2.4, color: c),
    );
  }
}

/// True when running in a browser. Handy for showing web-only fallbacks
/// (e.g. "camera not available on web").
const bool isWeb = kIsWeb;
