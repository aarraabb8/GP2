# Regression suite

What to run after a change, shortest first. Everything uses the local copy of the server.

| When | Run | Time on this PC |
|---|---|---|
| Every change | `flutter analyze` (0 errors, 0 warnings) and `flutter test` | 3 min |
| A change in `supabase/` | `tests/server/*.js` | 1 min |
| Before a push | `tests/e2e_booking.js`, `tests/edge.js`, `tests/fixes.js` | 9 min |
| A change in booking, lost connections, Log out | `tests/gaps.js`, after `e2e_booking.js` | 2 min |
| A change in cooks, rides, groups, rewards, admin | `tests/e2e_services.js`, `tests/admin.js` | 6 min |
| A change in sign-in or the account | `tests/accounts.js`, `tests/stories.js` | 5 min |
| A change of design | `tests/visual.js` in 390 px English light and Arabic dark | 4 min |
| A change in the separate demo build | `tests/demo.js` | 2 min |
| A change in Android, offline use or the start of the app | `tests/android.js` on the emulator, with a new release APK | 5 min and the build |
| Screens the explorer did not open | `tests/reach.js` | 5 min |
| Before a release | `/full-qa` | some hours |

Must always pass before a push: BK-01 to BK-11, ED-01, ED-02, ED-05, ED-08, ED-09, ACC-01 to ACC-05, ACC-09, all rule tests except the three known ones of B-05 and B-17.

Put the data back first with `lib/reset_data.sh`, because the booking stories are a chain and start from clean data. Run one story file at a time per result file: two at once overwrite each other's results.

Each fixed bug has a test that fails on the old code: `test/qa_fixes_test.dart` (code) and `tests/fixes.js` (running app).
