// The live JordanSide project ("JordanSide-dev"). Same values as the Flutter
// app (lib/core/config/supabase_config.dart). Only the publishable key belongs
// here: it is meant for client code, and the database's row-level security
// decides what each signed-in user may read or change. Override with
// VITE_SUPABASE_URL / VITE_SUPABASE_KEY in admin_web/.env.local if needed.
export const SUPABASE_URL: string = import.meta.env.VITE_SUPABASE_URL ?? 'https://nwtrhomjfaazotlvnjju.supabase.co';
export const SUPABASE_KEY: string = import.meta.env.VITE_SUPABASE_KEY ?? 'sb_publishable_NdSYeB9EPlv2PpAFiqnH3Q_V-p1owkx';
