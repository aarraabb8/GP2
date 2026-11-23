# Supabase — read before running anything

**Live project:** the team's GP1 database. It already has `users`, `tourists`,
`guides`, `trips`, `bookings`, `reviews`, `destinations` and `notifications`,
which were created in the dashboard and have no migration files here.

## Status of the files here (2026-11-24)

| File | Status |
|---|---|
| `migrations/20261119000000_digital_passport.sql` | Reviewed. Apply only after a full backup and the RLS inspection |
| `migrations/20261120000000_discovery_missions.sql` | Reviewed. Apply right after passport, under the same conditions |
| `unsafe_do_not_apply/UNSAFE_20261123_bookings_and_suggestions.sql.disabled` | **UNSAFE. Never apply.** It collides with GP1 `bookings`. It was moved out of `migrations/` and starts with a statement that aborts |

The replacement bookings migration, which builds on GP1 `trips`/`bookings` for
private guide bookings and adds new `group_trips` / `group_trip_bookings`
tables, is still a **draft**. It waits on the owner's schema inspection and the
team's decisions. It will be added to `migrations/` only after it has been
approved and tested on a staging copy.

## Rules

- Do **not** run `supabase db push` against the live project until the team
  agrees which files in `migrations/` should be applied. `db push` applies
  every file in `migrations/` that the remote has not recorded yet.
- Take a backup first (`pg_dump -Fc`). Never commit connection strings or the
  service-role key.
- Never move the `.disabled` file back into `migrations/`.
