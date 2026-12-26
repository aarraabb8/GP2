/// Public Supabase project settings used by the app.
///
/// Only the project URL and the *publishable* (anon) key belong here. Both are
/// safe to ship in a client: every table and storage bucket is protected by
/// Row Level Security. Never put a service-role key in the Flutter app.
///
/// The live project is the default. `--dart-define=JORDANSIDE_SUPABASE_URL=...`
/// and `JORDANSIDE_SUPABASE_KEY` point a test build at another server.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'JORDANSIDE_SUPABASE_URL',
    defaultValue: 'https://nwtrhomjfaazotlvnjju.supabase.co',
  );
  static const String publishableKey = String.fromEnvironment(
    'JORDANSIDE_SUPABASE_KEY',
    defaultValue: 'sb_publishable_NdSYeB9EPlv2PpAFiqnH3Q_V-p1owkx',
  );
}
