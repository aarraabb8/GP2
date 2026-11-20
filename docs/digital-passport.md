# Digital Passport — how it works and what is still needed

## What ships in the app now
- **Passport tab** (`lib/features/passport/`): cover, latest stamps, 8 region
  pages, 19 destination stamps, 6 optional achievements, visit history,
  stamp detail with a private memory note, check-in flow (venue QR,
  one-time location check-in, staff code), "stamp collected" moment.
- **Home V2** shows a compact passport card first, then search.
- **Catalogue** (`passport_catalog.g.dart`) and **stamp art**
  (`stamp_art.g.dart`) are generated from `tool/brand/stamps.py`, the same
  source used for the Figma components.

## What is deliberately NOT faked
- Real accounts use `PendingBackendPassportRepository`: the passport shows
  every stamp as locked, explains how each one is earned, and check-in
  says "not live yet". **No stamp is ever awarded without a verified visit.**
- **Demo mode only** (`--dart-define=JORDANSIDE_DEMO=true`, debug builds)
  uses `DemoPassportRepository`: check-ins are simulated on the device and
  labelled "Demo check-in (local only)".
- No camera/QR or GPS package is bundled yet, and the app never asks for
  location. Those arrive with the backend.

## Backend work needed (not done, needs approval)
1. Review and apply `supabase/migrations/20261119000000_digital_passport.sql`
   (additive only: new tables, RLS, `verify_check_in()` function, catalogue
   seed). It was **not** run.
2. Add surveyed coordinates (`latitude`, `longitude`, `geofence_m`) per stamp,
   and create rotating venue QR / staff codes (hashed) with partners.
3. Add `SupabasePassportRepository` implementing `PassportRepository`:
   - `load()` → `select stamp_id, collected_at, memory from passport_user_stamps`
   - `checkIn()` → `rpc('verify_check_in', …)` and map
     `collected / already_collected / rejected(reason)` to `CheckInResult`
   - `saveMemory()` → `update passport_user_stamps set memory = … `
4. Add `mobile_scanner` (QR) and `geolocator` (one-shot position, no
   background mode), request permission only after the explainer screen.
5. Switch `PassportStore.repository` to the Supabase repository for real users.

## Privacy
Location is sent once per check-in; only the computed distance and reported
accuracy are kept for auditing. No background location, no leaderboards, no
public profile. Export of a completed region as an image/PDF is a future
option and should default to private.
