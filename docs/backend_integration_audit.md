# JordanSide — Backend integration audit (Phase 1)

Status: **audit + proposal. Nothing was changed in any backend.** Khaled's backend could not be inspected: no code, URL or API documentation is in the repository. Everything marked "?" depends on `backend_questions_for_khaled.md`.

## 1. What exists (verified from the repository)

| Piece | Where | State |
|---|---|---|
| Supabase Auth (email + 6-digit OTP) | `lib/features/authentication/*`, `supabase_config.dart` | Used by the app (live GP1 project) |
| GP1 tables `users, tourists, guides, trips, bookings, reviews, destinations, notifications` | Live DB, created in the dashboard | **No migration files; columns and RLS not inspected** |
| Passport + Missions SQL (tables, RLS, `verify_check_in`, `submit_discovery_visit`, `review_discovery_visit`) | `supabase/migrations/` | Written and reviewed, **not applied** |
| Bookings / group trips / suggestions SQL | `supabase/unsafe_do_not_apply/` | **Disabled.** Collides with GP1 `bookings` |
| Flutter booking client | `lib/features/bookings/data/booking_remote.dart` | Calls 5 RPCs + 4 tables that aren't deployed; falls back to on-device storage |
| Khaled's backend | — | **Unknown** |

## 2. Integration matrix (current)

| Feature | Flutter needs | Endpoint today | Request / response | Status |
|---|---|---|---|---|
| Sign up / sign in / OTP / reset | Session token, user id | Supabase Auth | Supabase SDK | Working |
| User role (tourist / guide / partner / admin) | Role claim | ? | — | **Missing** |
| Profile + preferences (incl. private dietary data) | CRUD own profile | Supabase `users` / `tourists`? | — | Partial, unverified |
| Provider onboarding + documents | Upload, status | ? | — | **Missing** (UI is local only) |
| Admin verification | Queue, approve / reject, history | ? | — | **Missing** |
| Listings (group trip / private / experience) | Search, detail, sessions, seats | `group_trips_public` (not deployed) / GP1 `trips`? | — | **Missing** |
| Booking + capacity | Atomic seat hold, status | RPC `book_group_trip` (not deployed) | — | **Missing** |
| Private request | Request, accept / decline | RPC `request_private_guide` (not deployed) | — | **Missing** |
| Cancellation + refund status | Request, policy, status | RPC `request_booking_cancellation` (not deployed) | — | **Missing** |
| Payments | Checkout, webhook, refund | none | — | **Not started**; needs a provider contract |
| Reviews (verified booking only) | Create after completed booking | GP1 `reviews`? | — | Unknown |
| Notifications | Inbox, push | GP1 `notifications`? | — | Unknown |
| Places / restaurants catalogue | Search, detail, sources | GP1 `destinations`? + local Dart catalogues | — | Local only |
| AI plan | Create plan, store, feedback | none | See `ai_system_architecture.md` | **Not started** |
| Passport / Missions | Stamps, visits, review | Migrations written | RPC JSON | Ready to apply after approval |
| Suggest a place | Insert + photo | `place_suggestions` (not deployed) | — | **Missing** |
| Audit log | Admin actions | none | — | **Missing** |

## 3. Architecture options

| Option | Description | Pros | Cons |
|---|---|---|---|
| **A. Supabase only** | Postgres tables + RLS + RPCs + Edge Functions (AI, payments, webhooks); the admin app also uses Supabase | One system; the app already uses it; RLS gives row security; fast to build | Business logic split across SQL and functions; Khaled's work may be wasted |
| **B. Khaled's backend only** | Khaled's API owns auth, data and logic; Flutter and Admin call REST | One owner of logic; familiar to Khaled | Re-do auth (OTP flow exists on Supabase); more to build and host |
| **C. Supabase Auth + Khaled's API** | Supabase issues the JWT; Khaled's API verifies it (JWKS) and owns business logic; the database is Supabase Postgres or Khaled's DB | Keeps the working auth; clear logic owner | Two systems to run; needs a careful JWT/role contract |

**Recommendation:**
- If Khaled's backend is already substantial → **C**.
- If it's early or a prototype → **A**, with Khaled owning the SQL / RPC / Edge Function layer.

This is decided only after his answers.

**Either way:**
1. Roles come from the server (custom claim or `user_roles` table), never from the app.
2. Seat booking is one transaction with a row lock (`SELECT … FOR UPDATE`) or a conditional update (`seats_left >= n`), so there is no overbooking.
3. Every admin action writes an audit row.

## 4. Marketplace data model (needed regardless of option)

| Entity | Key fields |
|---|---|
| `provider` | id, user_id, type (licensed_guide / business / host), display_name, bio, region, languages[], specialties[], status (draft / pending / approved / suspended), created_at |
| `provider_verification` | provider_id, kind (identity / mota_guide_licence / commercial_registration / tourism_approval / venue_licence), document_ref (private storage), number, expires_on, checked_by, checked_at, result, notes |
| `listing` | id, provider_id, type (group_trip / private_tour / experience), title_en / ar, description, region, meeting_point (+ coords if verified), duration_min, min_group, max_group, price_per_person (minor units + currency), inclusions[], exclusions[], transport, food, age_min, accessibility, allergy_policy, cancellation_policy_id, status |
| `listing_session` | id, listing_id, starts_at, seats_total, seats_booked, status (open / full / cancelled) |
| `booking` | id, tourist_id, listing_id, session_id, seats, status (requested / confirmed / declined / cancelled_by_tourist / cancelled_by_provider / completed), gross_amount, currency, created_at |
| `payment` | booking_id, provider_ref, status, amount, fee, refunded_amount |
| `commission_rule` | scope (provider / category / default), rate_bps, valid_from / to |
| `booking_financials` | booking_id, gross, commission_amount, provider_earnings, settlement_status |
| `review` | booking_id (completed only), rating, text, created_at, moderation_status |
| `ai_plan` | id, user_id, request_json (minus private fields), plan_json, created_at |
| `analytics_event` | name (plan_created, local_match_shown, match_clicked, listing_viewed, booking_started, booking_confirmed…), plan_id, listing_id, ts. No personal content |
| `audit_log` | actor_id, action, target, before / after hash, ts |

## 5. Admin dashboard technology

**No web app exists.** Recommendation: **React + TypeScript (Vite)**, deployed as a static site.

| Option | Pros | Cons |
|---|---|---|
| React + TS (Vite) — **recommended** | Biggest ecosystem; table, chart and form libraries; Supabase JS SDK; easy static hosting | New codebase |
| Next.js | Server rendering, API routes | More hosting complexity; not needed for an internal tool |
| Flutter Web | Shares Dart models | You asked for it not to be Flutter; weaker for dense data tables |

**Requirements for the admin:**
- It talks to the same backend.
- Admin role is checked on the server for every call.
- It never holds the service-role key in the browser.

## 6. Step-by-step integration process (after Khaled answers)

1. Inspect the real GP1 schema + RLS (read-only `pg_dump --schema-only`) and Khaled's API docs.
2. Pick Option A / B / C together; write `backend_api_contract.md` (OpenAPI or RPC signatures + error codes).
3. Build on a **staging** copy of the database. Never on live.
4. Flutter: one repository interface per feature (already the pattern in `BookingRemote`); implement it against the contract; keep the demo implementation for demo mode.
5. Contract tests: run the Flutter client against staging in CI.
6. Admin app against the same contract.
7. Apply to production only with a backup and your explicit approval.
