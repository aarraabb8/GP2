/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_SUPABASE_URL?: string;
  readonly VITE_SUPABASE_KEY?: string;
  /** "true" brings back the old in-browser sample data. Off by default. */
  readonly VITE_ADMIN_DEMO?: string;
}
