/// Public Supabase project settings used by the app.
///
/// Only the project URL and the *publishable* (anon) key belong here. Both are
/// safe to ship in a client: every table and storage bucket is protected by
/// Row Level Security. Never put a service-role key in the Flutter app.
abstract final class SupabaseConfig {
  static const String url = 'https://nwtrhomjfaazotlvnjju.supabase.co';
  static const String publishableKey = 'sb_publishable_NdSYeB9EPlv2PpAFiqnH3Q_V-p1owkx';
}
