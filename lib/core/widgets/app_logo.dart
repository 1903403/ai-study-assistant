import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The Studia logo: an open book with a small four-point "spark" above it,
/// standing for "notes + AI insight".
///
/// It is drawn in code with a [CustomPainter] instead of an image file, so it
/// stays perfectly sharp at any size and needs no extra assets.
///
/// [progress] (0 → 1) lets the splash screen animate the drawing: the book
/// pages open first, then the spark appears. Leave it at 1 for a static logo.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 96,
    this.progress = 1,
    this.onDark = true,
  });

  /// Width and height of the square logo.
  final double size;

  /// Animation progress from 0 (nothing drawn) to 1 (complete logo).
  final double progress;

  /// True when drawn on a dark background (cream lines); false for espresso
  /// lines on a light background.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _LogoPainter(
          progress: progress.clamp(0, 1),
          lineColor: onDark ? AppColors.cream : AppColors.espresso,
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.progress, required this.lineColor});

  final double progress;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Split the animation into two phases:
    // 0.0–0.7 → the book opens, 0.55–1.0 → the spark pops in.
    final bookT = Curves.easeOutCubic.transform((progress / 0.7).clamp(0, 1));
    final sparkT = Curves.easeOutBack.transform(
      ((progress - 0.55) / 0.45).clamp(0, 1),
    );

    final stroke = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // ---- The open book ----------------------------------------------------
    // The spine is at the horizontal centre. Each page is a curved shape that
    // "opens" outwards as bookT goes from 0 to 1.
    final spineTop = Offset(w * 0.5, h * 0.42);
    final spineBottom = Offset(w * 0.5, h * 0.84);
    final spread = w * 0.38 * bookT; // how far the pages have opened

    Path page(double dir) {
      // dir = -1 for the left page, +1 for the right page.
      return Path()
        ..moveTo(spineBottom.dx, spineBottom.dy)
        ..quadraticBezierTo(
          spineBottom.dx + dir * spread * 0.55,
          spineBottom.dy - h * 0.06,
          spineBottom.dx + dir * spread,
          spineBottom.dy - h * 0.02,
        )
        ..lineTo(spineTop.dx + dir * spread, spineTop.dy - h * 0.02)
        ..quadraticBezierTo(
          spineTop.dx + dir * spread * 0.55,
          spineTop.dy - h * 0.06,
          spineTop.dx,
          spineTop.dy,
        );
    }

    if (bookT > 0) {
      // Soft gold fill behind the pages for depth.
      final fill = Paint()
        ..color = AppColors.gold.withValues(alpha: 0.28 * bookT)
        ..style = PaintingStyle.fill;
      for (final dir in [-1.0, 1.0]) {
        final p = page(dir)..close();
        canvas.drawPath(p, fill);
        canvas.drawPath(page(dir), stroke);
      }
      // The spine line.
      canvas.drawLine(spineTop, spineBottom, stroke);
    }

    // ---- The spark (four-point star) ---------------------------------------
    if (sparkT > 0) {
      final center = Offset(w * 0.5, h * 0.2);
      final r = w * 0.14 * sparkT;
      final spark = Path();
      // A four-point star: alternate long and short radii around a circle.
      for (var i = 0; i < 8; i++) {
        final angle = -math.pi / 2 + i * math.pi / 4;
        final radius = i.isEven ? r : r * 0.32;
        final pt = center + Offset(math.cos(angle), math.sin(angle)) * radius;
        i == 0 ? spark.moveTo(pt.dx, pt.dy) : spark.lineTo(pt.dx, pt.dy);
      }
      spark.close();
      canvas.drawPath(
        spark,
        Paint()
          ..shader = AppColors.goldGradient.createShader(
            Rect.fromCircle(center: center, radius: r),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.progress != progress || old.lineColor != lineColor;
}
