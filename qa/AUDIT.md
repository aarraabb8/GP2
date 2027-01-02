# Independent audit, 2 Jan 2027

The auditor took no part in the testing. My runs used the build on port 8837 after `build10.ready`, with the local copy of the server. The live server was not used. Results: `results/audit.json`. Pictures: `evidence/audit/`. Run again: `node automated-tests/tests/audit.js` (`ONLY=AU-02` for one).

## Is CONDITIONALLY READY fair?

**Yes, but not yet with the present text of the report.** The critical workflows passed in my own runs too, with my own steps. I found no critical problem and no way into the data of another account.

Before the verdict is used:

1. Add A-1 to the open problems, or fix it. It can lead to a double booking. I rate it medium, close to high. It needs a connection that breaks at the wrong moment, and no money is taken in the app. If the team rates it high, the verdict is not fair until it is fixed.
2. Correct two false PASS (BK-09 and AD-03, below).
3. Say that the fixes of B-08, B-10 and B-24 are only partly done.

## New problems

| Id | Level | Problem |
|---|---|---|
| A-1 | medium, close to high | The app says "Nothing was booked" when the seats are booked |
| A-2 | medium | The message still covers the main button on booking pages (B-08 is not finished) |
| A-3 | medium | The saved bookings stay on the device after Log out (B-24 says they are removed) |
| A-4 | low | Home shows the "no trips yet" text when the server does not answer |
| A-5 | low | Admin: "No refund" is already chosen in a dispute |
| A-6 | low | The notification "was accepted by the guide" is in English in the Arabic app (B-10 is not finished) |
| A-7 | low | Web with the screen reader layer on: text in a field is lost when the field is scrolled out of view |
| A-8 | low | Booking details: the price of a service is for one person, but the page does not say it |
| A-9 | low | A code pasted over a half written code gives a mixed code |

### A-1 False "Nothing was booked"

1. Open a trip, Reserve seats, Reserve.
2. The request reaches the server, and the connection breaks before the answer.
3. The app says "Can't reach JordanSide. Nothing was booked." The booking is confirmed in the database (AU-02).
4. Somebody who presses Reserve again can get a second booking. The server accepts a second booking of the same trip: my account has several.

The same with a private guide: the app says "It has not been sent to the guide" and keeps a copy "On this device", but the guide has the request (AU-04).

Cause: `booking_remote.dart:103-104` calls every broken connection `offline`. Only `timeout` is checked again (`booking_store.dart:345`, `448`, `533`). When the answer never comes, the app finds the booking and shows it (AU-03 passed). Cancelling has the same cause in the code; I did not run that one.

Advice: treat a break after sending like a timeout.

### A-2 Message over the button

Reserve fails, and the message lies on Reserve (button 724 to 768 px, message 716 to 780 px). Pressing at once does nothing (AU-12, `AU-12.jpg`). See `group_trips_screen.dart:615` and `my_bookings_screen.dart:578-588`. No file in `bookings/screens` uses `jsAboveButton`. Story ED-02 waits 4 seconds before it presses again, so it cannot see this.

### A-3 Saved bookings after Log out

Sign in, open Bookings, Account, Log out. The key `bookings_server_copy_<account>` is still there on the welcome page, after the app is opened again, and when another person signs in (AU-09). The app does not show it to the other person. It matters on a shared device. `profile_screen.dart:88-104` does not remove it.

### The small ones

- **A-4** `home_screen.dart:159` knows only `offline`, not `timeout`. Seen after 32 seconds (AU-15).
- **A-5** `More.tsx:25`. I wrote a note about giving half back and pressed Resolve. The traveller got "No refund was issued". Advice: no choice at the start.
- **A-6** `server_messages.dart:119-123` translates one sentence only (`AU-17_notifications.jpg`).
- **A-7** New activity: type in "What happens", scroll down and up, the text is gone. Without the screen reader layer the text stays (AU-19). It looks like a Flutter web problem. A phone was not checked. It can also disturb the browser stories, which use this layer.
- **A-8** 3 seats at JOD 24 and lunch at JOD 7 each: the page shows "7" and a total of 93 (`AU-17_booking.jpg`, `my_bookings_screen.dart:303-305`).
- **A-9** See "The new code field".

## The new code field (`code_boxes.dart`)

Read, with both screens, and run on the recovery page (AU-10). Good: paste, a second paste after pressing the boxes, six digits typed fast, Arabic digits, and a pasted sentence.

Small limits:

- "12" in the boxes and then a paste of 735264 gives 127352.
- A sentence with another number before the code takes the wrong digits ("2027: 318842" gives 202731).
- Pasting over a full code without pressing the boxes first changes nothing.

I did not run the sign-up page myself. `BUG_REPORT.md` and `bugs.json` still named the old file `code_paste.dart` for B-22 when I looked.

## False PASS and weak checks

I chose 27 pictures and compared them with their rows. Most show what the row says. These do not:

| Row | Problem |
|---|---|
| E2E-BK-09 | The title says that the admin resolves it with a refund and the traveller is told. The script stops when the admin sees the complaint. **False PASS.** I ran the rest: it works (AU-13) |
| AD-03 | The title says that the group adds an activity, it is approved and a guest sees it. The script stops at the button "New activity". **False PASS.** I ran the rest: it works, the guest part through the server only (AU-18) |
| E2E-BK-08 | Says 100 points. It only checks that the name of the trip is in the answer |
| ED-08 | Says "refresh in the middle of a form". No form is filled |
| ED-06 | Names several forms. Only Send feedback is tested. In the admin table the long text is cut off |
| ED-09 | The request never reaches the server, so A-1 was missed. The accepted words are also very loose |
| AD-07 | English left in the Arabic admin is written down, but never makes it fail |
| ED-07, PL-01 | ED-07 accepts almost any text. In PL-01 "remove a stop" is not checked |

The runner (`lib/case.js`) does not fail when the server answers with an error. A story can pass over one.

In the regression that I watched, five stories failed (ACC-02, ACC-03, ACC-04, E2E-RD-02, PL-01). The report now says 64 of 64, after a new build and changed scripts. I did not run those five again. The report should name them.

## What is missing

- **Controls:** 469 of 869 in the app and 62 of 99 in the admin site were not pressed by the explorer. The report says this correctly.
- **Wrong reason in `not_tested.json`:** `_PriceDialog` is "only in the demo build". In the code a real cook opens it to change a price (`cook_workspace_screen.dart:371`). No story does it.
- **No story found for:** a cook changing dishes, prices or days off; a company pausing an offer or taking a day off; cancelling a ride; hiding a review in the admin site.
- **Server functions whose names are in no rule test:** `cancel_ride`, `send_booking_message`, `set_ride_offer_paused`, `set_ride_day_off`, `close_experience_request`, and some that only read. (Messages are covered by story BK-05.) I tried four of them from a wrong account and all refused. For `cancel_ride` and `close_experience_request` the reason may have been the state of the row, so that is weak proof.
- **`docs/handoff/CURRENT_STATE.md`** still has `@@COMMIT@@` and `@@REST@@`, and says "pushed to testdev". The work is not committed. It says 21 problems, the report says 25.
- **Passwords:** `results/cases_accounts.json`, `results/first_round/cases_accounts.json` and `TEST_CASES.md` contain passwords of throwaway local accounts. Remove them before `qa/` goes to the public repository.

## My own runs

| Run | Result |
|---|---|
| AU-01 Group booking: 3 seats and a service, then cancel. Money, seats and reason checked in the database | PASS |
| AU-02 Booked, but the connection breaks | **FAIL** (A-1) |
| AU-03 Booked, and no answer comes | PASS |
| AU-04 Private request, the connection breaks | **FAIL** (A-1) |
| AU-05 Private request with an Arabic note, the guide accepts | PASS |
| AU-06 Food order. The cook gets the address only after the yes | PASS |
| AU-07 Admin rejects one trip with a reason and approves another | PASS |
| AU-08 Other accounts through the server, 37 checks | PASS |
| AU-09 Saved bookings after Log out | **FAIL** (A-3) |
| AU-10 Code field | PASS |
| AU-11 Start with a silent server: the bookings show within 8 seconds, Home does not say that it failed | **FAIL** (A-4) |
| AU-12 Message and the Reserve button | **FAIL** (A-2) |
| AU-13 Dispute resolved with 50 percent, the traveller is told | PASS |
| AU-14 The old map page and its bottom bar | PASS |
| AU-15 Home after the time limit | **FAIL** (A-4) |
| AU-16, AU-17 Free use in Arabic, 11 pages | PASS, with A-6 and A-8 |
| AU-18 A group adds an activity, the admin approves it | PASS |
| AU-19 Text lost with the screen reader layer | **FAIL** (A-7) |
| AU-20 Guest: no way to the level page found | PASS |

Notes on my runs:

- First tries of AU-01, AU-13, AU-14, AU-16, AU-17 and AU-18 were wrong because of my own script. I corrected the script and ran them again.
- AU-13: I opened the same complaint a second time in the local database.
- My runs left bookings, two trips, an order and an activity in the local copy.

## Not checked

A real phone, an iPhone, the live server, Google sign-in, the Gemini functions, the camera, positions on site, and my workflows in dark mode or other screen sizes. I did not repeat the server rule tests, the code tests or the Android stories. I saw only that the log of the code tests ends with 700 passed.

## What happened after this audit (written by the lead)

- A-1 to A-6, A-8 and A-9 are fixed: B-26 to B-33 in `BUG_REPORT.md`. A-7 is open as B-34.
- BK-09 now resolves the complaint with a 50 percent refund, AD-03 now adds and approves an activity.
- New stories in `tests/gaps.js`: lost answers, the message over the button, Log out, a cook, a transport company, hiding a review. E2E-RD-03 cancels a ride.
- The runs that failed during the audit: RD-02 was a mistake in the script (it did not open the ride first). ACC-02 was a real problem (B-25); ACC-03 and ACC-04 need the account that ACC-02 makes. PL-01 expected an empty list, but another run had left a plan.
- The passwords of the throwaway local accounts are masked.
- Still weak: ED-06, ED-07, ED-08 and AD-07 look at less than their names say. ED-09 never reaches the server; GP-01 and GP-02 cover that.
