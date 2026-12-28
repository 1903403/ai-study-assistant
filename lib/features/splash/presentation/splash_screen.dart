import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/env.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_logo.dart';
import '../../auth/presentation/auth_providers.dart';

/// The animated splash shown every time the app starts.
///
/// Sequence (about 2 seconds in total):
/// 1. The book in the logo opens and the gold spark pops in.
/// 2. The app name and tagline fade up underneath.
/// 3. We check whether a user is already signed in and go to Home or Welcome.
///
/// The *native* splash (a plain cream screen shown by Android/iOS while
/// Flutter itself loads) is configured separately with flutter_native_splash,
/// so the hand-off into this screen is seamless.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Drives the logo drawing from 0 to 1.
  late final AnimationController _logo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    // Run the animation and the "who is signed in?" check at the same time,
    // and wait for both, so a slow network never cuts the animation short and
    // a fast one never makes the user wait longer than the animation.
    await Future.wait([
      _logo.forward().orCancel.catchError((_) {}),
      ref.read(authStateProvider.future).catchError((_) => null),
      // A short pause after the animation so the finished logo "lands".
      Future<void>.delayed(const Duration(milliseconds: 2000)),
    ]);

    if (!mounted) return;
    final signedIn = ref.read(authRepositoryProvider).currentUser != null;
    context.go(signedIn ? Routes.home : Routes.welcome);
  }

  @override
  void dispose() {
    _logo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        // Full-screen espresso gradient: the brand's "hero" moment.
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // AnimatedBuilder repaints only the logo on each frame.
              AnimatedBuilder(
                animation: _logo,
                builder: (_, _) => AppLogo(size: 128, progress: _logo.value),
              ),
              const SizedBox(height: 28),
              Text(
                    Env.appName,
                    style: text.displayMedium?.copyWith(
                      color: AppColors.cream,
                      letterSpacing: 1.5,
                    ),
                  )
                  // flutter_animate: fade + slide up, starting after the book opens.
                  .animate()
                  .fadeIn(delay: 700.ms, duration: 600.ms)
                  .slideY(begin: 0.3, curve: Curves.easeOutCubic),
              const SizedBox(height: 8),
              Text(
                'Your personal study companion',
                style: text.bodyLarge?.copyWith(
                  color: AppColors.gold,
                  letterSpacing: 0.4,
                ),
              ).animate().fadeIn(delay: 1000.ms, duration: 600.ms),
            ],
          ),
        ),
      ),
    );
  }
}
