import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gives the whole app synchronous access to [SharedPreferences] (simple
/// key-value storage on the device: settings, flags).
///
/// Loading SharedPreferences is async, so we load it once in `main()` and
/// inject it with `ProviderScope(overrides: [...])`. After that, any provider
/// can read it without `await`.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main() (or in tests).',
  );
});
