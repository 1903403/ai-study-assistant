import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../core/config/env.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_logo.dart';

/// The first screen a signed-out user sees.
///
/// Layout, top to bottom:
/// * A curved espresso "hero" panel holding an auto-playing carousel that
///   shows off what the app can do.
/// * A welcome headline.
/// * "Create an account" (primary) and "I already have an account" buttons.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _pageController = PageController();
  Timer? _autoPlay;

  /// The feature highlights shown in the carousel.
  static const _slides = [
    _Slide(
      icon: Icons.auto_stories_rounded,
      title: 'Notes, summarised',
      body: 'Upload slides, PDFs or photos of your notes and get the key points in seconds.',
    ),
    _Slide(
      icon: Icons.psychology_alt_rounded,
      title: 'Hard topics, made simple',
      body:
          'Ask anything. Get explanations pitched at your level, step by step.',
    ),
    _Slide(
      icon: Icons.emoji_events_rounded,
      title: 'Quiz yourself, ace the exam',
      body: 'Practice quizzes from your own notes, with feedback on your weak spots.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Advance the carousel every 4 seconds, looping back to the start.
    _autoPlay = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_pageController.hasClients) return;
      final next = ((_pageController.page ?? 0).round() + 1) % _slides.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoPlay?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          // On wide screens (desktop browser) keep the content phone-width
          // and centred instead of stretching edge to edge.
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  // ---- Hero panel with the carousel ------------------------
                  Expanded(
                    flex: 6,
                    child: _HeroPanel(
                      controller: _pageController,
                      slides: _slides,
                    ),
                  ),

                  // ---- Welcome text + buttons ------------------------------
                  Expanded(
                    flex: 4,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children:
                              [
                                    Text(
                                      'Welcome to ${Env.appName}',
                                      textAlign: TextAlign.center,
                                      style: text.headlineLarge,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Study smarter, not longer. Your AI tutor is ready when you are.',
                                      textAlign: TextAlign.center,
                                      style: text.bodyLarge?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const Spacer(),
                                    FilledButton(
                                      onPressed: () =>
                                          context.push(Routes.signUp),
                                      child: const Text('Create an account'),
                                    ),
                                    const SizedBox(height: 12),
                                    OutlinedButton(
                                      onPressed: () =>
                                          context.push(Routes.signIn),
                                      child: const Text(
                                        'I already have an account',
                                      ),
                                    ),
                                  ]
                                  // Stagger each element in from below.
                                  .animate(interval: 80.ms)
                                  .fadeIn(duration: 500.ms)
                                  .slideY(
                                    begin: 0.25,
                                    curve: Curves.easeOutCubic,
                                  ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Data for one carousel slide.
class _Slide {
  const _Slide({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;
}

/// The espresso panel at the top, with a curved bottom edge.
class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.controller, required this.slides});

  final PageController controller;
  final List<_Slide> slides;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ClipPath(
      clipper: _CurvedBottomClipper(),
      child: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SizedBox(height: 16),
              const AppLogo(size: 44),
              Expanded(
                child: PageView.builder(
                  controller: controller,
                  itemCount: slides.length,
                  itemBuilder: (context, i) {
                    final s = slides[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _GlowingIcon(icon: s.icon),
                          const SizedBox(height: 28),
                          Text(
                            s.title,
                            textAlign: TextAlign.center,
                            style: text.headlineMedium?.copyWith(
                              color: AppColors.cream,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.body,
                            textAlign: TextAlign.center,
                            style: text.bodyLarge?.copyWith(
                              color: AppColors.cream.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              // Animated dots: the active one stretches into a pill.
              SmoothPageIndicator(
                controller: controller,
                count: slides.length,
                effect: ExpandingDotsEffect(
                  dotHeight: 8,
                  dotWidth: 8,
                  expansionFactor: 3.2,
                  spacing: 6,
                  activeDotColor: AppColors.gold,
                  dotColor: AppColors.cream.withValues(alpha: 0.35),
                ),
              ),
              const SizedBox(height: 56),
            ],
          ),
        ),
      ),
    );
  }
}

/// A large icon sitting in a softly glowing gold circle.
class _GlowingIcon extends StatelessWidget {
  const _GlowingIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    // Slightly smaller on short screens so everything fits.
    final small = MediaQuery.sizeOf(context).height < 700;
    final d = small ? 96.0 : 124.0;

    return Container(
          width: d,
          height: d,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.goldGradient,
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(alpha: 0.45),
                blurRadius: 40,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Icon(icon, size: d * 0.46, color: AppColors.espressoDeep),
        )
        // A gentle, endless "breathing" scale.
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scaleXY(end: 1.05, duration: 1800.ms, curve: Curves.easeInOut);
  }
}

/// Clips a rectangle so its bottom edge is a smooth downward curve.
class _CurvedBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const depth = 36.0;
    return Path()
      ..lineTo(0, size.height - depth)
      ..quadraticBezierTo(
        size.width / 2,
        size.height + depth,
        size.width,
        size.height - depth,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
