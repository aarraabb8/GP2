# JordanSide — QA test plan

## How to run
```
flutter pub get
flutter test
flutter run -d chrome --web-port 8787 --dart-define=JORDANSIDE_DEMO=true
```
The planner evaluation prints a line such as `Planner eval: 98 engine cases, soft expectations X/Y passed`. Soft misses are listed underneath.

## Automated today

| Area | File | What it proves |
|---|---|---|
| Planner engine | `test/planner_engine_test.dart` | For 98 requests: no overlaps, correct day count and dates, drive limits, only real catalogue ids, no invented meal prices, listing eligibility (approval, allergies, age, seats), budget respected or disclosed. Also: commission can't change ranking; unapproved and undeclared-allergy listings are excluded |
| Transport & restaurants | `test/transport_and_food_test.dart` | Tariff maths; published fares only where sourced; every restaurant has sources |
| Passport, progress, missions, bookings logic, trips | existing tests | See each file |
| Navigation | `test/passport_test.dart` | New tabs; Plan tab opens from "Plan your first trip"; per-tab stacks; Arabic tab order |

## Manual scenarios (run in Chrome, demo mode)

| # | Scenario | Expected |
|---|---|---|
| 1 | Plan tab → defaults → Build my plan | 4 days, labelled costs, "No AI language model connected" note, unverified list |
| 2 | Plan with nut allergy | The DEMO Madaba cooking experience never appears in the plan |
| 3 | Plan with a child aged 5 | DEMO Petra sunrise (10+) and Rum jeep (6+) not in the plan |
| 4 | Budget 50 JOD, 5 days | "Over budget" warning if known costs exceed it |
| 5 | Must include Wadi Rum, max drive 2 h | Warning about driving time |
| 6 | Save to My Trips | Snackbar; the Trips tab shows the plan |
| 7 | Home → Local trips strip (demo) | DEMO tag on every card; the sheet says it's an example |
| 8 | Non-demo run | Strip shows the honest empty state; Plan shows "Local trips appear once providers are approved" |
| 9 | Arabic | Plan screens fully translated; tabs mirrored |
| 10 | Home avatar | Opens Profile as a page (not a tab) |

## Not testable yet (blocked)

These need the backend contract:
- real bookings and capacity races
- provider approval
- admin permissions
- payments and refunds
- push notifications
- offline map downloads
