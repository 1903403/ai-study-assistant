// Renders the in-code AppLogo widget to every PNG the platforms need (native
// splash, Android, iOS and web icons), so there is one source of truth.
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
/// [pixels] is the PNG's width; the vector logo is redrawn at that size, so
/// small icons stay sharp instead of being a shrunken photo.
Future<void> _render(
  WidgetTester tester,
  Widget child,
  double size,
  String path, {
  double? pixels,
}) async {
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
    final image = await boundary.toImage(pixelRatio: (pixels ?? size) / size);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// The logo on the espresso gradient. [radius] > 0 gives a rounded tile, for
/// places that show the icon as-is; phones that apply their own mask need 0.
Widget _tile({double logo = 720, double radius = 0}) => Container(
  decoration: BoxDecoration(
    gradient: AppColors.heroGradient,
    borderRadius: BorderRadius.circular(radius),
  ),
  alignment: Alignment.center,
  child: AppLogo(size: logo),
);

const _res = 'android/app/src/main/res';
const _ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';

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
    await _render(tester, _tile(), 1024, 'assets/images/app_icon.png');

    // Android: old-style icons, plus the foreground layer of the adaptive
    // icon (Android 8+), whose logo must stay inside the central 66 of 108dp.
    const densities = {
      'mdpi': 1.0,
      'hdpi': 1.5,
      'xhdpi': 2.0,
      'xxhdpi': 3.0,
      'xxxhdpi': 4.0,
    };
    for (final MapEntry(key: name, value: scale) in densities.entries) {
      await _render(
        tester,
        _tile(radius: 200),
        1024,
        '$_res/mipmap-$name/ic_launcher.png',
        pixels: 48 * scale,
      );
      await _render(
        tester,
        const Center(child: AppLogo(size: 600)),
        1080,
        '$_res/mipmap-$name/ic_launcher_foreground.png',
        pixels: 108 * scale,
      );
    }

    // iOS: "Icon-App-20x20@2x.png" is 20 × 2 = 40 pixels wide.
    final iosName = RegExp(r'Icon-App-([\d.]+)x[\d.]+@(\d)x\.png$');
    for (final file in Directory(_ios).listSync()) {
      final m = iosName.firstMatch(file.path);
      if (m == null) continue;
      await _render(
        tester,
        _tile(),
        1024,
        file.path,
        pixels: double.parse(m[1]!) * int.parse(m[2]!),
      );
    }

    // Web: browser tab, home screen, and maskable (extra padding) versions.
    await _render(
      tester,
      _tile(logo: 860, radius: 220),
      1024,
      'web/favicon.png',
      pixels: 96,
    );
    for (final px in [192.0, 512.0]) {
      final n = px.toInt();
      await _render(tester, _tile(), 1024, 'web/icons/Icon-$n.png', pixels: px);
      await _render(
        tester,
        _tile(logo: 600),
        1024,
        'web/icons/Icon-maskable-$n.png',
        pixels: px,
      );
    }
  });
}
