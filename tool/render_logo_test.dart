// Renders the in-code AppLogo widget to PNG files used by the native splash
// screen and the launcher icon, so there is one source of truth for the logo.
//
// Run it (only when the logo changes) with:
//   flutter test tool/render_logo_test.dart
// then:
//   dart run flutter_native_splash:create
//
// It lives in tool/ (not test/) so the normal `flutter test` run in CI skips it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ai_study_assistant/core/theme/app_colors.dart';
import 'package:ai_study_assistant/core/widgets/app_logo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders [child] at [size] logical pixels and writes it to [path].
Future<void> _render(
  WidgetTester tester,
  Widget child,
  double size,
  String path,
) async {
  final key = GlobalKey();
  tester.view.physicalSize = Size.square(size);
  tester.view.devicePixelRatio = 1;

  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox.square(dimension: size, child: child),
        ),
      ),
    ),
  );

  // toImage must run outside the fake-async test zone.
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('render logo PNGs', (tester) async {
    addTearDown(tester.view.reset);

    // Classic splash image: transparent background, logo fills ~ the image.
    await _render(
      tester,
      const Padding(padding: EdgeInsets.all(48), child: AppLogo(size: 672)),
      768,
      'assets/images/splash_logo.png',
    );

    // Android 12+ splash: 1152×1152 with the logo inside the central circle
    // (Android masks everything outside a 768px-diameter circle).
    await _render(
      tester,
      const Center(child: AppLogo(size: 560)),
      1152,
      'assets/images/splash_logo_android12.png',
    );

    // Launcher icon: logo on the espresso gradient, for later use.
    await _render(
      tester,
      Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        alignment: Alignment.center,
        child: const AppLogo(size: 720),
      ),
      1024,
      'assets/images/app_icon.png',
    );
  });
}
