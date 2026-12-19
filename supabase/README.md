# Supabase: read before running anything

**Live project:** JordanSide-dev. The GP1 tables (`users`, `tourists`,
`guides`, `reviews`, `destinations`, `notifications`, `complaints` and others) were built
in the dashboard and have no migration files here.

## Applied migrations (last updated 2026-12-19)

Every file in `migrations/` is already applied to the live project. Each file
is the exact SQL that Supabase recorded, under the same version number, so
`supabase db push` will not run any of them again.

| Version | File | What it does |
|---|---|---|
| 20261216123003 | `digital_passport.sql` | Passport regions, stamps, check-ins |
| 20261216123045 | `discovery_missions.sql` | Photo missions, `submit_discovery_visit`, `mission-photos` bucket |
| 20261216123406 | `app_bookings_bridge.sql` | `group_trips`, `app_bookings`, cancellations, booking RPCs, `my_bookings` view |
| 20261216123451 | `suggestions_feedback_profile_sync.sql` | Place suggestions, `app_feedback` view, profile sync to `public.users` |
| 20261216123608 | `tighten_booked_seats_grant.sql` | Signed-out users cannot read booking views |
| 20261216130954 | `group_trips_admin_review.sql` | Tourists see a trip only after an admin approves it |
| 20261216133511 | `connect_handoff_features_to_app_bookings.sql` | Reviews, complaints, notifications, ranking and guide approval work on `app_bookings` |
| 20261216133606 | `retire_handoff_booking_flow.sql` | Closes API access to the old `trips` / `bookings` / listings tables (nothing deleted) |
| 20261216151714 | `destination_and_guide_profiles.sql` | Destination photos, activities, prices; guide profile fields; `guide_profiles()` |
| 20261216151945 | `seed_five_real_destinations.sql` | Petra, Wadi Rum, Jerash, Dead Sea, Ajloun Castle with credited photos |
| 20261216151953 | `fix_burdah_arabic_name.sql` | Corrects one Arabic activity name |
| 20261216152030 | `fix_guides_profile_guard_invoker.sql` | Makes the guide profile guard actually block self-edits of ratings and status |
| 20261216152120 | `admin_updates_guides.sql` | Admins can edit guide rows (for example verify a licence) |
| 20261216154034 | `group_trips_visible_to_tourists.sql` | Fixes approved group trips being hidden from tourists |
| 20261219113940 | `content_catalog_tables.sql` | Towns, restaurants, hidden gems, achievements, offline map areas; passport colours and mission texts |
| 20261219114952 | `seed_content_catalog.sql` | Copies that content from the Dart files, unchanged |
| 20261219115100 | `photo_uploads.sql` | Ownership checks on every photo, `place_photos` with admin review, private file listing |
| 20261219115156 | `photo_uploads_hardening.sql` | Security scanner follow-up for the photo functions |

How the app should read the data:
- Destinations and guide profiles: [`DESTINATIONS_AND_GUIDES_API.md`](DESTINATIONS_AND_GUIDES_API.md)
- Restaurants, hidden gems, passport, missions, offline maps and photo uploads:
  [`CONTENT_AND_PHOTOS_API.md`](CONTENT_AND_PHOTOS_API.md)

The first two replace the older `20261119000000_digital_passport.sql` and
`20261120000000_discovery_missions.sql` (removed; they are in git history).

## Design decision (2026-12-16)

- Bookings use `group_trips` + `app_bookings`, the tables the Flutter app calls.
- The old `trips`, `bookings`, `trip_listings`, `budget` and related functions
  are retired. They were empty. API access is revoked; the tables still exist.
- Only approved guides create trips. Only admins make a trip visible
  (`review_group_trip`).

## Rules

- Never move `unsafe_do_not_apply/UNSAFE_20261123_bookings_and_suggestions.sql.disabled`
  into `migrations/`. It collides with existing tables and was never applied.
- New changes go in a new file with a newer version number. Do not edit a file
  that is already applied.
- Take a backup first (`pg_dump -Fc`). Never commit connection strings or the
  service-role key.
