import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/storage/preferences.dart';

/// App entry point.
///
/// Anything that must be ready *before* the first frame is loaded here:
/// device preferences now, and the Supabase client from milestone 2.
Future<void> main() async {
  // Required before using plugins (like SharedPreferences) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  runApp(
    // ProviderScope stores the state of every Riverpod provider.
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const StudiaApp(),
    ),
  );
}
