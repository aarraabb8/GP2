# JordanSide — Implementation status & roadmap (2026-12-10)

**Legend:**
- **Done** = in the working tree, analyzer clean (0 errors / 0 warnings)
- **Needs test run** = `flutter test` not yet run on this machine
- **Blocked** = waiting on someone

## Phase status

| Phase | Status |
|---|---|
| 0 Audit | **Done**: `master_product_audit.md` |
| 1 Research & architecture | **Done**: IA, journeys, AI architecture, backend audit, business model |
| 2 Figma | **Done for the core.** Page "V4 · 01": 21 screens, 76 prototype links, 4 flows (tourist marketplace, AI plan, Explore/Trip/offline/Profile, provider + admin review), and Tab Bar V4. **Not done:** Arabic RTL copies of V4 screens, onboarding V4, full Guide/Partner app sets, the full Admin set (17 older admin screens exist on page 90) |
| 3 Dataset & AI prototype | **Done (engine).** See the next table |
| 4 Backend contract | **Blocked on Khaled**: `backend_questions_for_khaled.md` |
| 5 App implementation | **Partly done.** See the second table below |
| 6 Full QA | Not started; plan in `qa_test_plan.md` |
| 7 Competition readiness | Demo script in `competition_demo_plan.md` |

### Phase 3 detail

**Done:**
- Planning engine in `lib/features/planner/engine/`:
  - ranker without commission
  - eligibility rules (approval, age, allergies, seats, dates)
  - route and day allocation
  - schedule
  - leg costs from sourced fares
  - independent `PlanChecker`
- 108-case bilingual evaluation set + `test/planner_engine_test.dart`

**Not done:**
- LLM parsing and explanation (needs a key and a server function)
- learning-to-rank (needs real logs)

### Phase 5 detail

**Done:**
- Tabs are now Home · Explore · **Plan** · Trips · Passport.
- Profile opens from the Home avatar.
- The Plan tab is the new questionnaire → engine → plan screen, with honest labels, a local-trip match card, a compare sheet, and saving to My Trips.
- Home has a "Local trips & experiences" strip: DEMO in demo mode, an honest empty state otherwise.

**Blocked:**
- real listings, bookings, provider accounts, the admin web app

## Files changed today (2026-12-10)

**New:**
- `lib/features/planner/engine/{planner_models, planner_catalog, trip_planner_engine, demo_marketplace}.dart`
- `lib/features/planner/screens/plan_screen.dart`
- `lib/features/planner/widgets/local_trips_strip.dart`
- `test/planner_engine_test.dart`
- `data/eval/planner_eval_cases.json`
- docs (this folder)

**Modified:**
- `lib/core/navigation/root_shell.dart` (tabs)
- `lib/features/discover/screens/home_screen.dart` (avatar → profile page, planner → Plan tab, local trips strip)
- `lib/features/discover/widgets/discover_widgets.dart` (legacy tab index mapping)
- `lib/features/trips/plan_trip_sheet.dart` (AI option → Plan tab)
- `test/passport_test.dart` (navigation test for the new tabs)
- `test/audit_test.dart` (Local food now opens the restaurant list, which changed on Dec 1)

**Kept, not deleted:** the old `ai_planner` screens. They are now unreachable from the app; delete them only with your approval.

## Next steps (in order)

1. Run `flutter test` and fix anything red.
2. Khaled's answers → choose architecture A/B/C → write `backend_api_contract.md` → staging DB.
3. Provider accounts (role at signup) + document upload to private storage + admin approval. This unlocks real listings.
4. Admin web app (React + TS): verification queue first, then listings, bookings, audit log.
5. Booking with an atomic seat check (server), notifications.
6. LLM layer for Plan: parse free text → `TripRequest`, explain plan; run the 10 parser-stage eval cases.
7. Offline map hosting (PMTiles) + region download.
8. Arabic RTL V4 screens in Figma; Guide/Partner app screens; QA phase.

## Update — 2026-12-10, 01:30

**Code** (analyzer: 0 errors / 0 warnings; `flutter test` still to be run):
- The Explore tab is now `PlacesExploreScreen`, which shows places only:
  - hidden gems
  - the 22 sourced restaurants
  - the map
  - fare estimates
  - destinations grouped by town; each opens its passport stamp
- The old `ExploreScreen` file is kept; it is no longer a tab.
- The trip details screen has a "Getting around & offline" section, linking to:
  - Maps & offline access (regions)
  - Fare estimates

**Figma:**
- Arabic RTL copy of V4 Home.
- Admin web A2 (bookings & commission; no revenue until payments exist) and A3 (audit log).
- In the Arabic Home, the section headers inside shared components stay in LTR order. That needs an RTL variant of the Section Header component.

**Still open, and why:**
- **Arabic copies of the other 20 V4 screens:** same method as Home; not done yet.
- **Raising the local-trips strip to the top of Home:** waiting for the test run.
- **Removing the legacy `DiscoverNav` and old screens:** needs your approval to delete files.
- **Hosting offline map files:** needs a storage/CDN decision.
- **Browser walkthrough:** needs the app running on your PC.

## Browser walkthrough — 2026-12-10, 01:40 (Chrome, 375×812, demo mode)

| Finding | Severity | Status |
|---|---|---|
| Plan: the allergy rule works. With a nut allergy, the DEMO Madaba cooking is excluded, and the Rum jeep (allergy policy undeclared) is excluded | ✓ | Verified |
| Plan: the route went Amman → Jerash → back to Amman (backtracking) | Fix | Fixed: the engine now starts at the arrival town and moves to the nearest town |
| Plan: the heading "Local trips that fit" appeared next to "no local trip matched" | Fix | Fixed: the heading depends on whether a trip is in the plan |
| Selected FilterChips showed dark text on dark green (Interests, Allergies) | Fix | Fixed globally in the chip theme |
| Passport tab icon was oversized and not centred in the tab bar | Fix | Fixed (centred in its pill) |
| Explore → destination jumped to the Passport tab and showed nothing | Fix | Fixed: opens the stamp inside Explore. `RootShell.openStamp` now waits a frame |
| After saving a plan, Trips opened on "Upcoming (0)" with the plan hidden under "Plans" | Fix | Fixed: opens the saved plan's details, and the message says Trips › Plans |
| Home still says "Tell the AI planner…" | Copy | Fixed: "Tell the planner…" |
| Home still has the old "Explore Jordan" photo grid and the "Meet local Jordan" grid below the new sections | Known | Duplicates the IA plan; will be trimmed when legacy cleanup is approved |

These fixes need a **hot restart** (press `R` in the `flutter run` terminal) and a new `flutter test` run.
