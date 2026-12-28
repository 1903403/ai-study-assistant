import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/adaptive.dart';
import 'auth_providers.dart';

/// TEMPORARY stand-in for the sign-in and sign-up screens.
///
/// Milestone 1 only needs the navigation flow to work end to end. In
/// milestone 2 this file is deleted and replaced by the real email/password
/// forms and the 5-step onboarding.
///
/// The button signs in with the fake repository, so the demo can reach Home.
class PlaceholderAuthScreen extends ConsumerStatefulWidget {
  const PlaceholderAuthScreen({super.key, required this.isSignUp});

  final bool isSignUp;

  @override
  ConsumerState<PlaceholderAuthScreen> createState() =>
      _PlaceholderAuthScreenState();
}

class _PlaceholderAuthScreenState extends ConsumerState<PlaceholderAuthScreen> {
  bool _loading = false;

  Future<void> _continue() async {
    setState(() => _loading = true);
    // No need to navigate manually: when the auth state changes, the router's
    // redirect sends the now signed-in user to Home automatically.
    await ref
        .read(authRepositoryProvider)
        .signIn(email: 'chiamaka@example.com', password: 'demo-password');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final title = widget.isSignUp ? 'Create your account' : 'Welcome back';

    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: text.headlineLarge),
                const SizedBox(height: 12),
                Text(
                  'The full form arrives in milestone 2. For now, continue with the demo account.',
                  textAlign: TextAlign.center,
                  style: text.bodyLarge,
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: _loading ? null : _continue,
                  child: _loading
                      ? AdaptiveSpinner(
                          color: Theme.of(context).colorScheme.onPrimary,
                        )
                      : const Text('Continue with demo account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
