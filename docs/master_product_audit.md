# JordanSide — Master product audit (Phase 0)

Date: 2026-12-10 · Branch `testdev` (HEAD `5aee566`, one commit ahead of origin, plus uncommitted work from Dec 1).

**How this was checked:**
- the working tree on disk (file contents, not the Dec-1 report)
- the Supabase folder
- the test folder
- the Figma file "JordanSide – Redesign V1", inspected read-only

**What was not checked:**
- `flutter test` has not been run in this audit; Flutter isn't available in my workspace, so you must run it on Windows.
- The app was not run in a browser for this audit.
- Khaled's backend: no backend code, API docs or URLs are in the repository.

---

## 1. Summary in one paragraph

JordanSide has a large, mostly well-built **tourist UI**: 140 Dart files and about 70 screens, bilingual, with an RTL-aware theme. Its strongest real logic is the **Digital Passport and Discovery Missions**: real server functions are written, and progress, levels and challenges are tested.

Almost everything that makes it a **marketplace** is **UI or local demo only**:
- Guide and partner sign-up never leaves the phone.
- Group trips and bookings call Supabase functions whose migration is disabled as unsafe, so the app falls back to on-device storage.
- Guide and provider profiles are fictional.
- No admin app exists.

The **AI planner is a template generator**, not AI.

The product is also **organized around features rather than the tourist's goal**. The same purpose — "find something run by a local" — is reachable through:
- Guides
- Packages
- Experiences
- Group trips
- Private guide
- "Meet local Jordan"
- Local food
- Transport

These are scattered between Home and Explore. That is the main reason it feels disorganized.

---

## 2. Feature inventory

**Status key:**
- **V** = fully implemented and verified by tests
- **UI-B** = UI implemented, backend missing
- **P** = partial
- **D** = demo only
- **R** = research only
- **N** = not implemented
- **X** = broken or duplicated

| Feature | Existing UI | Working logic | Backend | Missing work | Status | Recommendation |
|---|---|---|---|---|---|---|
| Onboarding & auth (signup, 6-digit OTP, recovery, interests, where-to) | 11 screens | Supabase Auth email OTP | Supabase Auth (live) | Role selection (tourist / guide / partner) is not part of auth | P | Keep; add a role at signup and route guides/partners to their app shell |
| Demo mode | Banner, demo user | `--dart-define=JORDANSIDE_DEMO=true`, debug only | none | — | V | Keep for competition demo; extend to seed marketplace data |
| Home | 584-line screen | Static sections; personal "continue" card from local trips | Reads Supabase profile | Hierarchy is generic-destination first; local trips are a small banner | X | **Redesign local-first** (see IA doc) |
| Explore / categories / search / filters / results | 6 screens | Filters work on `demoPlaces` (static) | none | No real destination catalogue | D | Merge into one Explore with typed results |
| Map | `map_screen` with flutter_map (dev OSM tiles) | Restaurant-town pins only | none | Uses its own legacy bottom bar (`DiscoverNav`) inside the shell | P / X | One map component, launched from Explore and Trip |
| Hidden gems + audio stories | 2 screens | Static data + audio | none | Sources for stories not recorded | D | Keep as a differentiator; add sources |
| Destination detail, gallery, saved | 3 screens | Saved list local | none | No backend; no coordinates | D | Single Place detail used by all lists |
| Restaurants (22 real, sourced) | list + detail | Filters, sources, directions by search URL | none | No coordinates; no dietary/allergen data | P | Becomes Explore → Food; allergen = "confirm with restaurant" |
| Home kitchens (`LocalFoodScreen`) | 1 screen | Fictional providers, labelled DEMO | none | Home food needs a municipal licence + JFDA approval | D | Move under the marketplace as a "food experience" category |
| Transport estimator | 1 screen | Tariff maths, cited fares, tests | none | Fares can go stale | P | Keep; use inside the trip day view |
| Transport providers | 1 screen | Fictional, labelled DEMO | none | — | D | Becomes the partner category "transport" |
| Guides list / guide details / reviews / verification sheet | 4 screens | Fictional guides, ratings marked "sample" | GP1 `guides` table exists in live DB (not inspected) | Real profiles, real reviews, licence check | D | Replace with **marketplace provider profile** |
| Packages / package detail | 2 screens | Fictional | none | Duplicates group trips | X | **Merge into "Local trips"** |
| Experiences | 1 screen | Static | none | Duplicates packages / food / gems | X | **Merge into "Local trips & experiences"** |
| Group trips (book seats) | 580-line screen | Local booking store; seat logic | RPC `book_group_trip` — **migration disabled (unsafe)** | Approved schema on GP1 tables | UI-B | Core marketplace flow; needs backend contract |
| Private guide request | 334-line screen | Local; availability RPC | RPCs in the disabled migration | Same | UI-B | Core marketplace flow |
| Guide trips (guide side: publish, participants) | 454-line screen | Local | RPCs in the disabled migration | Guide app shell, auth role | UI-B | Move into the Guide app |
| My bookings, cancellation, refund status | 523 lines + confirmation | Local store; cancellation policy maths tested | RPC `request_booking_cancellation` disabled | Payments, refunds | UI-B | Keep logic; refunds only with a real payment provider |
| Trip builder (custom trip, add transport/food) | trip details 397 | Local `TripPlanStore` (tested) | none | — | P | Becomes "My Trips → plan" |
| Trips hub (Upcoming / Plans / Past) | 380 lines | Local | none | — | P | Keep as the "My Trips" tab |
| AI Trip Planner | setup + plan screens | **Template generator** (`planner_request.dart` builds stops per day); no model, no catalogue IDs | none | Everything AI | N (labelled AI) | Rebuild per `ai_system_architecture.md`; rename honestly until then |
| Digital Passport (stamps, regions, achievements) | 3 screens + widgets | Catalogue (8 regions, 21 stamps), local + Supabase repo | Migration `20261119` written, **not applied** (README) | Apply after backup + review | P | Keep: signature feature |
| Passport progress (points, levels, challenges) | progress screens | Pure logic, tests | none (computed) | Rewards with real value | P | Rewards from partners (see business doc) |
| Discovery Missions (offline visit + camera + provisional stamp) | 8 screens, 7 services | Queue, sync, private photos; 43 tests | Migration `20261120` with `submit_discovery_visit` / `review_discovery_visit`, **not applied** | Apply; admin review UI | P | Keep; admin review lives in the Admin app |
| Offline maps | `offline_maps_screen` (510) | Download state machine; "not hosted" when no URL | none (no map files hosted) | Hosted PMTiles per region | P | Keep the UX; host vector PMTiles (see IA §7) |
| Guide & partner sign-up | 1 controller + 11 tiny view files | Local draft; "under review" screens are static | none | Upload, verification, admin approval | D | Rebuild as the provider onboarding of the Guide/Partner app |
| Notifications | 68-line screen | Static | GP1 `notifications` table (not inspected) | — | D | Later milestone |
| Emergency | 1 screen | Static numbers | none | Verify numbers + sources | P | Keep; place in Profile → Safety |
| Suggest a place | 2 files | Uploads to Supabase table + storage | `place_suggestions` is **only in the disabled migration** | Approved table | UI-B | Keep; admin moderation |
| Profile & settings | 2 screens (472 lines) | Supabase profile read/write | Supabase | — | P | Move entry to the Home header avatar |
| Reviews / ratings | `reviews_screen` | Fictional | GP1 `reviews` table (not inspected) | Only verified-booking reviews | D | Reviews only after a completed booking |
| Payments | Figma only (D10–D13) | none | none | Provider contract (PayTabs / HyperPay / APS operate in Jordan) | N | Pay-on-site or "request to book" until a provider is approved |
| Admin dashboard | **none in code**; 17 desktop screens in Figma (AD1–AD17) | — | — | Whole app | N | Separate web app (see recommendation in the backend doc) |
| Guide app (dashboard, requests, listings, earnings) | Figma 26 screens; in code only the guide-trips screen | — | — | Most of it | N / UI-B | Flutter role shell in the same codebase |
| Partner app | Figma 6 screens (P4–P9) | — | — | All | N | Flutter role shell |

**Untrue or invented content still present** (must be removed in the redesign):
- "Guide fee from JOD 20" on Home and in `booking_config.dart` is not a sourced figure.
- Fictional guide and provider names are used in bookings, sample trips and tests.
- `GpReviewCard` shows a fixed "★ 5.0".

---

## 3. Duplications and dead ends (main causes of confusion)

1. **Seven entry points for "something run by locals":**
   - Home quick chips (Guides, Packages, Experiences)
   - Home "Meet local Jordan" grid (guides, food, transport, packages)
   - Home group-trip banner
   - Home private-guide banner
   - Explore categories
   - the guide details "add transport/food" links
   - the trip details "add more" links

   They open **different screens with different data** for the same idea.
2. **Two navigation systems.** `DiscoverNav` (the legacy bottom bar) is still referenced in 9 files inside the 5-tab `RootShell`. Some screens push their own tab bar and use `pushReplacement` to jump between Home and Explore.
3. **Packages vs Group trips vs Experiences** are three models of the same object, a scheduled local-run trip.
4. **Guide profile exists twice:**
   - `guide_details_screen` (689 lines)
   - the provider profile, plus the verification sheet
5. **AI planner** is a Home tile, a "start here" card and a Trips sheet option, but it produces a template, not a marketplace-aware plan.
6. **Offline maps** live under Missions only. A tourist preparing a trip won't look there.

---

## 4. Backend state (verified from files)

- **Supabase project:** the team's live GP1 database. Per `supabase/README.md`, it already has `users`, `tourists`, `guides`, `trips`, `bookings`, `reviews`, `destinations` and `notifications`. They were created in the dashboard with **no migration files**, and their real columns and RLS were not inspected.
- **Flutter calls these, which are not deployed by any approved file:**
  - tables: `group_trips`, `group_trips_public`, `my_bookings`, `booking_settings`, `place_suggestions`, `app_feedback`
  - RPCs: `book_group_trip`, `check_guide_availability`, `request_private_guide`, `request_booking_cancellation`, `trip_participants`
  - Their definitions are only in `unsafe_do_not_apply/…disabled`.
  - The app catches the failure (`BookingBackendUnavailable`) and stores bookings on the device.
- **Passport and Missions migrations** are written and reviewed but **not applied**.
- **Khaled's backend:** nothing in the repository. Framework, auth, endpoints and hosting are all unknown. See `backend_questions_for_khaled.md`.

---

## 5. Figma state (inspected read-only)

File "JordanSide – Redesign V1" has 15 pages:
- 00 Start · 01 Architecture · 02 Design system
- 03 V1 tourist prototype (131 phone screens, with labels saying which are superseded)
- 04–09 V3 feature pages
- 10 Guide & provider (26 guide + 6 provider screens)
- 11 RTL & Dark · 12 Proposed · 90 Admin (17 desktop screens, marked "deferred") · 98 Archive

**Strengths:**
- the brand system (Basalt / Limestone / Olive / Brass)
- Passport, Missions and Bookings V3
- a complete guide trip-creation wizard (GD1–GD9)
- admin verification queue, review and disputes

**Problems:**
- V1 and V3 coexist; superseded frames are labelled but still in the prototype.
- No local-first Home exists.
- No marketplace provider profile with a meaningful verification explanation.
- No AI questionnaire / plan-vs-local-trip comparison.
- The admin was designed before the marketplace / commission model.

---

## 6. Tests

10 test files, about 130 test cases:
- missions 43
- bookings 28
- passport 13 + progress 13
- others

They cover logic well and UI lightly.

**Not run in this audit.** Next step: `flutter test` on Windows.

---

## 7. Biggest risks

1. **Legal:** a marketplace that lets anyone publish "guided tours" breaks Jordanian law.
   - All tourist guides need a Ministry of Tourism and Antiquities licence (Airbnb's Jordan guidance for hosts).
   - The JSTA warns that practising a tourism profession without a licence can mean 6 months to 1 year in prison or a fine (Jordan Times).
   - Law No. 9 of 2024 changed the system to "ministerial approval" for tourism professions (FAOLEX summary).

   → Provider categories and verification must reflect this.
2. **Backend ownership is unclear.** Is it Supabase (GP1), Khaled's backend, or both? Nothing can be integrated until this is answered.
3. **Payments:** a real payment provider is needed before "book & pay". PayTabs, HyperPay and Amazon Payment Services operate in Jordan (Jordan Times; PayTabs). Each needs a merchant agreement.
4. **Invented content** in demo data could be mistaken for real during the competition.
