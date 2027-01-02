# Final QA report, 2 Jan 2027

## Verdict: CONDITIONALLY READY

Every critical workflow passes on a local copy of the server, in the release build, and no critical or high problem is open. It is not READY, because four things could not be tested here: a real phone, a signed-in account on the live server, the Gemini planner and chat, and the positions of the stamps on site. This report does not say that the app has no more problems.

To become READY:

1. One person signs in on the live server once per role and repeats BK-01 to BK-06 (`REGRESSION_SUITE.md`).
2. The same on one real Android phone, with the camera.
3. ayham and Khaled decide on `supabase/manual_setup/2027-01-02_PROPOSAL_qa_server_fixes.sql` (B-05, B-17).
4. The test accounts are removed before real people use the app.

## Results

| What | Result |
|---|---|
| Stories through the real screens (booking 11, services 8, admin 7, hard cases 10, accounts 9, after the audit 7, other 6, fixes 6, demo 4, Android 4) | 72 of 72 passed |
| Server rules on the local copy | 1,294 of 1,297 |
| Code tests | 708 of 708 |
| Analyzer | 0 errors, 0 warnings, 200 notes |
| Screens opened | 134 of 163 |
| App controls | 632 of 869 seen, 400 pressed |
| Admin controls | 86 of 99 seen, 37 pressed |

Numbers come from `results/summary.json`; the details are in `TEST_CASES.md`, `TEST_COVERAGE_MATRIX.csv` and `EXECUTION_LOG.md`.

**First round (before the fixes):** 42 of 46 stories passed, 1,294 of 1,297 server rules. **Now:** see the table. The three rules that fail belong to B-05 and B-17 and pass when the proposal file is used (tested on a second local copy, and undone again).

## What the numbers do not show

- The explorer presses a control and looks for an error or a wrong page. A pressed control is not a full test of its feature. The stories are.
- 469 of 869 controls in the app and 62 of 99 in the admin site were not pressed by the explorer. Part of them were used by the stories, which it does not count. 29 of 163 screens were not opened: 4 cannot be reached in the code, and `results/not_tested.json` has the reason for each of the others
- The four demo stories ran before the last fixes. The other 68 ran on the last build.
- The controls were counted on a build from before the fixes, because that build reports what is pressed. The stories ran on the fixed release build.

## Problems

34 found: 0 critical, 0 high, 15 medium, 19 low. 30 fixed and tested again. `BUG_REPORT.md` has each one.

Open:

| Id | What | Why it is open |
|---|---|---|
| B-05 | The server accepts the same booking many times when it is sent at the same moment. The app itself sends it once (ED-01) | The fix is in the proposal file and waits for Khaled |
| B-17 | An inner function can be called from outside. It gives no data | Same file |
| B-34 | Web version with a screen reader: text in a field is lost when the field scrolls out of view | Looks like Flutter itself on the web. Not proven, and not seen without a screen reader |
| B-18 | Some chips and small links are 30 to 36 px high, 48 is advised | A design decision of V5 |

Questions for Khaled are in his note: K36 to K39, Q16 to Q18.

## Fixes that the second round corrected

- The first fix for the black message (B-08) moved it on every page, and it then covered "Leave the activity". The second was only on the sign-up pages (B-27). Now the message measures the fixed bar of the page.
- The first fix for a server that does not answer (B-04) could empty the bookings list after 12 seconds. Found while fixing B-24.
- The browser test for "no internet" went offline only after the page was open. Android showed what it missed (B-24).

- The first fix for the email code (B-22) kept six separate fields, which still lost digits when somebody typed fast (B-25). One story failed twice only while the PC was busy, and that was the reason. It is now one field.

## Security

843 of 845 rule checks passed: one account reading or changing another's data, guests, roles, files, and functions called from outside. The two others are B-17. No secret key or password is in the project or in the app (only the public key that the app needs). This round only read the live server and changed nothing there.

## Speed (release web build, this PC)

First load 1.6 s and 14.9 MB before compression, later 0.5 to 0.9 s. Changing a tab 56 to 171 ms. Scrolling: middle frame 6 ms, worst 36 ms. Memory 88 MB in the browser, 111 MB on Android. A phone was not measured.

## Look

390, 320, 768 and 1280 px, English and Arabic, light and dark, guest and signed in: no broken layout and no error in the console. Evidence: `evidence/visual/`.

## Tools

| Tool | State |
|---|---|
| Playwright (library and the `playwright-cli` skill) | Works. All browser stories use it |
| Playwright MCP | Works (checked on the admin sign-in page). Good for looking around by hand |
| Maestro 2.14, ADB, Android emulator (Android 35) | Work. Two flows and `tests/android.js` |
| Supabase MCP | Works. Used only to read the live server |
| Flutter widget and unit tests | 708 passed |
| Flutter `integration_test` | Not set up. It needs a new package in the app; Maestro covers the same flows on the release build |

## Not tested

- A real phone, an iPhone, and calls, WhatsApp and SMS opening on a phone.
- The live server signed in. Google sign-in.
- `plan-trip` (Gemini) and `travel-chat`: they do not run on the local copy. The planner without them passed (PL-01).
- The camera mission in this round. It ran on the emulator on 27 Dec.
- Jobs that run by themselves on a schedule, as a clock. Their functions were called by hand.
- Food orders, rides and activities after opening the app without internet. Only bookings are kept on the phone; the page says that the list can be incomplete.
- An old browser, Safari, Firefox.

## Independent audit

Another agent that took no part in the testing read the code and the results and used the app by itself. The critical workflows passed in its runs too, and it found no way into another account's data. It found nine problems (B-26 to B-34), two stories that stopped too early (BK-09, AD-03) and four areas without a story. Eight problems are fixed and the stories are there now. Its report, with what was done after it, is `AUDIT.md`.

The most important one was B-26: when the connection broke after the server had saved a booking, the app said "Nothing was booked". The audit rated it medium, close to high. It is fixed and has its own story (GP-01).

Some hard cases still look at less than their names say (ED-06, ED-07, ED-08, AD-07).
