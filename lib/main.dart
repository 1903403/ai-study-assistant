import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/storage/preferences.dart';

/// App entry point.
///
/// Anything that must be ready *before* the first frame is loaded here:
/// device preferences and (unless we're in demo mode) the Supabase client.
Future<void> main() async {
  // Required before using plugins (like SharedPreferences) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  if (!Env.useFakeBackend) {
    // Connects to our Supabase project and restores any saved session, so a
    // returning user is still signed in. The anon/publishable key is public
    // by design: Row Level Security protects the data.
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabasePublishableKey,
    );
  }

  runApp(
    // ProviderScope stores the state of every Riverpod provider.
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const StudiaApp(),
    ),
  );
}
