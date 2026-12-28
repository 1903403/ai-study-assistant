/// Build-time configuration, read from `--dart-define` flags.
///
/// Values are baked in when the app is compiled, e.g.
///
/// ```sh
/// # Demo mode: fake data, no sign-in, no network (used for the web demo).
/// flutter run -d chrome --dart-define=DEMO=true
///
/// # Real backend (milestone 2 onwards).
/// flutter run --dart-define=SUPABASE_URL=https://xyz.supabase.co \
///             --dart-define=SUPABASE_ANON_KEY=... \
///             --dart-define=AI_API_URL=https://study-ai.onrender.com
/// ```
///
/// Only **public** values belong here. The Supabase anon key is designed to be
/// public (Row Level Security protects the data). Secret keys such as the
/// Gemini API key live only on the Python server, never in the app.
abstract final class Env {
  /// The app's display name. Change it here and it updates everywhere.
  static const appName = 'Studia';

  /// When true, the app swaps in fake repositories with sample data, so it
  /// works with no backend at all. The public web demo always uses this, so a
  /// recruiter never opens a dead link when free-tier servers are asleep.
  static const isDemo = bool.fromEnvironment('DEMO');

  /// Supabase project URL (public).
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Supabase anon / publishable key (public, protected by RLS).
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Base URL of the Python FastAPI AI service hosted on Render.
  static const aiApiUrl = String.fromEnvironment('AI_API_URL');
}
