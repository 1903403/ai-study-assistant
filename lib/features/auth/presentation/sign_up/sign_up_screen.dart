import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/adaptive.dart';
import '../widgets/auth_widgets.dart';
import 'sign_up_controller.dart';
import 'sign_up_steps.dart';

/// The 5-step sign-up flow.
///
/// Layout: a header (back button, "Step 2 of 5", animated progress bar, the
/// step's title), the current step's content sliding in from the side, and a
/// Continue button pinned to the bottom. Text controllers live here, not in
/// the steps, so typed answers survive moving back and forth.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  // Name step
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  // Details step (university)
  final course = TextEditingController();
  final institution = TextEditingController();
  // Preferences step
  final goal = TextEditingController();
  // Account step
  final accountFormKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();

  // Used to slide the next step in from the right, or the previous from the left.
  bool _forward = true;

  @override
  void dispose() {
    for (final c in [
      firstName,
      lastName,
      course,
      institution,
      goal,
      email,
      password,
      confirm,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  SignUpController get _controller =>
      ref.read(signUpControllerProvider.notifier);

  void _back() {
    FocusScope.of(context).unfocus();
    setState(() => _forward = false);
    // On the first step "back" leaves the flow entirely.
    if (!_controller.back()) context.pop();
  }

  Future<void> _continue() async {
    FocusScope.of(context).unfocus();
    final step = ref.read(signUpControllerProvider).step;

    if (step != SignUpStep.account) {
      setState(() => _forward = true);
      _controller.next();
      return;
    }

    // Final step: validate the account form, then create the account.
    if (!accountFormKey.currentState!.validate()) return;
    final signedIn = await _controller.submit(
      email: email.text,
      password: password.text,
    );
    if (!mounted || signedIn == null) return; // error is shown in the form
    if (!signedIn) await _showConfirmEmailDialog();
    // If signed in, the router redirect takes the user Home automatically.
  }

  Future<void> _showConfirmEmailDialog() async {
    await showAdaptiveDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: const Text('Confirm your email'),
        content: Text(
          'We\'ve sent a link to ${email.text.trim()}. Open it to activate '
          'your account, then sign in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (mounted) context.pushReplacement(Routes.signIn);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signUpControllerProvider);
    final canContinue = isStepComplete(state.step, state.profile);
    final isLast = state.step == SignUpStep.account;
    final copy = stepCopy(state.step, state.profile);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      // Android back button / iOS swipe goes back a step instead of quitting.
      canPop: state.step == SignUpStep.name,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  // ---- Header ------------------------------------------------
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 20, 0),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          icon: Icon(AppIcons.back(context)),
                          onPressed: state.submitting ? null : _back,
                        ),
                        Expanded(
                          child: _ProgressBar(
                            value: state.stepNumber / SignUpState.totalSteps,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          '${state.stepNumber} of ${SignUpState.totalSteps}',
                          style: text.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ---- Step content -------------------------------------------
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        // Incoming step slides from the right when moving
                        // forward, from the left when going back.
                        final isIncoming = child.key == ValueKey(state.step);
                        final dir = (_forward == isIncoming) ? 1.0 : -1.0;
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(
                              begin: Offset(0.15 * dir, 0),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        );
                      },
                      child: SingleChildScrollView(
                        key: ValueKey(state.step),
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(copy.title, style: text.headlineLarge),
                            const SizedBox(height: 8),
                            Text(
                              copy.subtitle,
                              style: text.bodyLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 28),
                            _stepBody(state),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ---- Bottom actions -----------------------------------------
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.error != null) ...[
                          ErrorBanner(message: state.error!),
                          const SizedBox(height: 12),
                        ],
                        LoadingButton(
                          label: isLast ? 'Create my account' : 'Continue',
                          loading: state.submitting,
                          onPressed: canContinue ? _continue : null,
                        ),
                        if (state.step == SignUpStep.name || isLast)
                          AuthSwitchLink(
                            prompt: 'Already have an account?',
                            action: 'Sign in',
                            onTap: () => context.pushReplacement(Routes.signIn),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The form for the current step.
  Widget _stepBody(SignUpState state) {
    switch (state.step) {
      case SignUpStep.name:
        return NameStep(firstName: firstName, lastName: lastName);
      case SignUpStep.level:
        return const LevelStep();
      case SignUpStep.details:
        return DetailsStep(course: course, institution: institution);
      case SignUpStep.preferences:
        return PreferencesStep(goal: goal);
      case SignUpStep.account:
        return AccountStep(
          formKey: accountFormKey,
          email: email,
          password: password,
          confirm: confirm,
          onSubmit: _continue,
        );
    }
  }
}

/// Thin rounded progress bar that animates between steps.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: v,
          minHeight: 8,
          color: scheme.primary,
          backgroundColor: scheme.outlineVariant,
        ),
      ),
    );
  }
}
