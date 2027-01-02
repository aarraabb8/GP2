# Bugs

Critical 0, high 0, medium 15, low 19. Fixed 30 of 34.

| Id | Severity | Title | State |
|---|---|---|---|
| B-01 | medium | Guides' trips are listed with the latest date first | fixed |
| B-02 | low | Places come from Z to A and the planner reads its place list backwards | fixed |
| B-03 | medium | The traveller never sees why the guide declined | fixed |
| B-04 | medium | A booking call has no time limit | fixed |
| B-05 | medium | The server accepts the same booking many times at once | open on the live server, waits for the team |
| B-06 | medium | The admin is not told that trips wait for approval | fixed |
| B-07 | medium | After a trip is completed the guide sees 'No bookings yet' and the income is gone | fixed |
| B-08 | medium | The black message covers the main button | fixed |
| B-09 | low | Empty first and last name get no words, only a border | fixed |
| B-10 | low | The text of the review reminder is in English | fixed |
| B-11 | low | '1 seats left' and '2 seat(s)' | fixed |
| B-12 | low | A trip that its guide hid, or that was rejected, is called Suspended | fixed |
| B-13 | low | The field promises trips and people but searches places only | fixed |
| B-14 | low | Progress bars read a lonely number | fixed for the shared bars |
| B-15 | low | An old promise: 'Pin-on-map selection arrives with the map feature' | fixed |
| B-16 | low | When the session has ended the message speaks about a service that is not connected | fixed |
| B-17 | low | A trigger function can be called from outside | open on the live server, waits for the team |
| B-18 | low | Several chips and small links are 30 to 36 px high | open, a design decision |
| B-19 | low | The message box has no name for screen readers; document names in mixed capitals | fixed |
| B-20 | low | The picture is narrower than its card and the press effect covers an empty area | fixed |
| B-21 | medium | Without internet the app says that the booking can no longer be cancelled | fixed |
| B-22 | medium | A code pasted from the email fills only the first box | fixed |
| B-23 | medium | In Arabic the code boxes run from right to left, so the code reads backwards | fixed |
| B-24 | medium | The app opened without internet shows no bookings and says "No upcoming trips" | fixed |
| B-25 | medium | Digits of the email code are lost or mixed when typed fast | fixed |
| B-26 | medium | "Nothing was booked" although the booking was saved | fixed |
| B-27 | medium | After a failed booking the message still lies on Reserve | fixed |
| B-28 | medium | The saved bookings stay on the device after Log out | fixed |
| B-29 | low | Home says that there are no trips when the server is silent | fixed |
| B-30 | low | "No refund" is already chosen | fixed |
| B-31 | low | Several sentences of the server are in English | fixed |
| B-32 | low | The price of a service is for one person and the page does not say it | fixed |
| B-33 | low | A code pasted over a half written code is mixed; a sentence with another number before the code takes the wrong digits | fixed |
| B-34 | low | Text in a field is lost when the field scrolls out of view | open, web with a screen reader only |

## B-01 Guides' trips are listed with the latest date first

- Severity: medium
- Where: Group trips, trips of a place, guide listings
- Steps: Places > Guides' trips
- Expected: The nearest trip first
- Seen: 27 March first, January last
- Cause: order('starts_at') without ascending: true sorts backwards: lib/features/bookings/data/booking_remote.dart
- Found by: E2E-BK-03, visual t320_en/trips
- State: fixed
- Fix: ascending: true in booking_remote.dart
- Tested again: FX-01 PASS, qa_fixes_test.dart

## B-02 Places come from Z to A and the planner reads its place list backwards

- Severity: low
- Where: Places, planner
- Steps: Places, 'All places'; build a plan
- Expected: A to Z; the planner list in the order the team set (position)
- Seen: Backwards, so equal scores are decided by the wrong end of the list
- Cause: Same missing ascending: true: discover_store.dart:33, planner_place_source.dart:15
- Found by: code check after B-01
- State: fixed
- Fix: ascending: true in discover_store.dart and planner_place_source.dart
- Tested again: FX-02 PASS

## B-03 The traveller never sees why the guide declined

- Severity: medium
- Where: Private guide request
- Steps: Guide declines a request with a reason; the traveller opens the booking
- Expected: The reason of the guide
- Seen: Declined, without the reason
- Cause: The view my_bookings has no decline_reason; the app reads that field: my_bookings_screen.dart
- Found by: E2E-BK-11
- State: fixed
- Fix: The app reads the reason of its own declined bookings from app_bookings
- Tested again: E2E BK-11, qa_fixes_test.dart

## B-04 A booking call has no time limit

- Severity: medium
- Where: Reserve seats
- Steps: The server takes the request and never answers
- Expected: A message after a reasonable time that tells what to do
- Seen: The button turns for ever
- Cause: booking_remote.dart _guard has no timeout; the rest of the app uses 12 seconds
- Found by: ED-02, ED-09
- State: fixed
- Fix: 12 seconds, then the app reads the bookings again: shows the booking if it arrived, else says it is not certain
- Tested again: ED-02, ED-09 PASS, qa_fixes_test.dart

## B-05 The server accepts the same booking many times at once

- Severity: medium
- Where: Server: book_group_trip
- Steps: Five identical calls in the same second from one person
- Expected: One booking
- Seen: Five bookings
- Cause: book_group_trip has no check for a repeated call. The app itself blocks a double press (ED-01), so this needs a broken connection or a direct call
- Found by: server/concurrency.js
- State: open on the live server, waits for the team
- Fix: Ready in supabase/manual_setup/2027-01-02_PROPOSAL_qa_server_fixes.sql
- Tested again: On a local copy: 6 of 6, undo file tested too

## B-06 The admin is not told that trips wait for approval

- Severity: medium
- Where: Admin site, Listings
- Steps: A guide publishes a trip; open the admin site
- Expected: A number beside Listings like the other pages, waiting trips on top
- Seen: No number; the trip is somewhere in a list sorted by date
- Cause: App.tsx badge has no entry for listings; Listings() does not sort
- Found by: E2E-BK-02
- State: fixed
- Fix: Number beside Listings, box on Overview, waiting trips first
- Tested again: FX-05 PASS

## B-07 After a trip is completed the guide sees 'No bookings yet' and the income is gone

- Severity: medium
- Where: Guide: Listings, Calendar, Earnings
- Steps: Finish a trip with 2 travellers; provider mode > Listings, Earnings
- Expected: 2 of 3 booked, JOD 40
- Seen: 0 of 3, 'No bookings yet', not in Earnings
- Cause: group_trip_booked_seats counts only pending and confirmed bookings, not completed ones
- Found by: visual g390_ar/listings
- State: fixed
- Fix: The app counts finished bookings of past trips itself. The server function is in the proposal too
- Tested again: FX-03 PASS, qa_fixes_test.dart

## B-08 The black message covers the main button

- Severity: medium
- Where: Recovery code, sign-up code, guide and partner sign-up
- Steps: Forgot password > Send code; or guide sign-up > Submit without documents, then upload
- Expected: The button can be pressed
- Seen: About 4 seconds the message lies on Verify or Submit
- Cause: snackBarTheme floats at the bottom edge, where the main button is
- Found by: ACC-05, ACC-07
- State: fixed
- Fix: These pages have the main button fixed at the bottom. Their messages now have a margin above it (jsAboveButton in v5_kit.dart). A first try moved the messages of the whole app; the second test showed that they then covered 'Leave the activity', so that was taken back
- Tested again: ACC-05 PASS (button pressed while the message shows), qa_fixes_test.dart

## B-09 Empty first and last name get no words, only a border

- Severity: low
- Where: Sign up
- Steps: Continue with an empty form
- Expected: 'Enter your first name'
- Seen: Only the colour of the border
- Cause: signup_screen.dart gives error: true without a text
- Found by: ACC-01
- State: fixed
- Fix: Two sentences in signup_screen.dart
- Tested again: ACC-01, FX-06 PASS

## B-10 The text of the review reminder is in English

- Severity: low
- Where: Notifications in Arabic
- Steps: Arabic, Notifications after a finished trip
- Expected: Arabic
- Seen: Rate your guide, destination, transport and food for ...
- Cause: Only titles are translated in notification_list.dart
- Found by: visual t390_ar/notifications
- State: fixed
- Fix: notificationBodyAr in server_messages.dart
- Tested again: FX-04 PASS, qa_fixes_test.dart

## B-11 '1 seats left' and '2 seat(s)'

- Severity: low
- Where: Seats
- Steps: A trip with one seat left
- Expected: 1 seat left
- Seen: 1 seats left
- Cause: No singular in English
- Found by: E2E-BK-04
- State: fixed
- Fix: Singular in English, number forms in Arabic
- Tested again: code check, analyzer

## B-12 A trip that its guide hid, or that was rejected, is called Suspended

- Severity: low
- Where: Admin site, Listings
- Steps: Guide turns off 'Visible to travellers'
- Expected: Hidden by the guide / Rejected
- Seen: Suspended, as if the admin did it
- Cause: liveApi.ts maps three states to one
- Found by: crawl guide.petra, admin listings
- State: fixed
- Fix: Hidden by the guide and Rejected are their own states
- Tested again: FX-05 PASS

## B-13 The field promises trips and people but searches places only

- Severity: low
- Where: Home search
- Steps: Home > search
- Expected: The words match what it finds
- Seen: 'Search trips, places, people' opens 'Search places'
- Cause: home_screen.dart:245
- Found by: crawl t_tabs
- State: fixed
- Fix: The field says 'Search places'
- Tested again: redesign_test.dart, visual t390_en2/home

## B-14 Progress bars read a lonely number

- Severity: low
- Where: Screen readers
- Steps: Screen reader on a trip card or the points card
- Expected: Only the sentence beside the bar
- Seen: '14 of 14 seats left, 0', 'Your points, 33'
- Cause: LinearProgressIndicator adds its own value
- Found by: semantics tree of every card
- State: fixed for the shared bars
- Fix: ExcludeSemantics around the two shared bars. Bars of the offline map and passport pages are unchanged
- Tested again: labels in the semantics tree

## B-15 An old promise: 'Pin-on-map selection arrives with the map feature'

- Severity: low
- Where: Suggest a place
- Steps: Suggest a place, step 1
- Expected: What can be done now
- Seen: The map exists since December
- Cause: suggest_place_screen.dart:185
- Found by: SG-01
- State: fixed
- Fix: New sentence
- Tested again: visual t390_en2/suggest

## B-16 When the session has ended the message speaks about a service that is not connected

- Severity: low
- Where: Send feedback
- Steps: Session ended on the server, Send
- Expected: Sign in again
- Seen: 'the feedback service is not connected yet or you are offline'
- Cause: profile_settings_screens.dart:378 has one text for every failure
- Found by: ED-07
- State: fixed
- Fix: Own message for an ended session
- Tested again: FX-06 PASS

## B-17 A trigger function can be called from outside

- Severity: low
- Where: Server
- Steps: Call touch_updated_at through the API
- Expected: Refused
- Seen: Reachable (does nothing useful)
- Cause: Missing revoke
- Found by: server/security.js
- State: open on the live server, waits for the team
- Fix: In the same proposal file
- Tested again: On a local copy: 845 of 845

## B-18 Several chips and small links are 30 to 36 px high

- Severity: low
- Where: Touch size
- Steps: Planner interests, theme buttons, 'See all', 'Forgot password?'
- Expected: 44 to 48 px to press
- Seen: 18 to 36 px
- Cause: Chosen in the V5 design
- Found by: results/visual_*.json
- State: open, a design decision
- Fix: None. Changing it means changing the approved V5 design

## B-19 The message box has no name for screen readers; document names in mixed capitals

- Severity: low
- Where: Admin site, provider page
- Steps: Open a provider
- Expected: Labels; 'Tourist guide licence'
- Seen: Only a grey hint; 'tourist guide licence'
- Cause: Other.tsx
- Found by: AD-05
- State: fixed
- Fix: Document name fixed. The message box already has an aria-label, so that part was not a bug
- Tested again: code check

## B-20 The picture is narrower than its card and the press effect covers an empty area

- Severity: low
- Where: Home, small trip cards
- Steps: Home, scroll to the small trip cards
- Expected: Picture as wide as the card
- Seen: Picture about 80% of the width, a grey box under the text when the mouse is over it
- Cause: home_screen.dart _MiniTrip gives the picture no width and fills the whole strip
- Found by: visual t320_en/home2, t390_ar/home2
- State: fixed
- Fix: Width and press area in _MiniTrip
- Tested again: visual t390_en2/home2

## B-21 Without internet the app says that the booking can no longer be cancelled

- Severity: medium
- Where: Cancel a booking
- Steps: Open a booking, internet off, Cancel booking, confirm
- Expected: Cannot reach JordanSide, not cancelled, try again
- Seen: 'This booking can no longer be cancelled in the app.'
- Cause: my_bookings_screen.dart used one sentence for a refusal and for a lost connection
- Found by: reading the code of the first fixes again, then ED-10
- State: fixed
- Fix: Own sentences for offline, signed out and no answer
- Tested again: ED-10

## B-22 A code pasted from the email fills only the first box

- Severity: medium
- Where: Sign-up code, recovery code
- Steps: Copy the six digits, paste into the first box
- Expected: All six boxes are filled
- Seen: Only the first digit stays
- Cause: Each box takes one character and throws the rest away
- Found by: ACC-02 once mixed digits while the PC was busy, then a closer look
- State: fixed
- Fix: CodeBoxes in lib/features/authentication/code_boxes.dart: one real field drawn as six boxes
- Tested again: ACC-09, qa_fixes_test.dart

## B-23 In Arabic the code boxes run from right to left, so the code reads backwards

- Severity: medium
- Where: Sign-up code, recovery code, Arabic
- Steps: Arabic, forgot password, type 123456
- Expected: 123456 as in the email
- Seen: 654321 to the eye
- Cause: The row of boxes followed the direction of the page
- Found by: reading the code for B-22
- State: fixed
- Fix: The row is always left to right
- Tested again: ACC-09

## B-24 The app opened without internet shows no bookings and says "No upcoming trips"

- Severity: medium
- Where: Bookings tab, Home
- Steps: Sign in, have a confirmed booking, close the app, turn the internet off, open it, Bookings
- Expected: The bookings of the last time, and a line that the list can be old
- Seen: Upcoming 0, "No upcoming trips"
- Cause: The bookings of the server were kept in memory only. Also, an answer that took more than 12 seconds emptied the list (a side effect of the fix for B-04)
- Found by: Android emulator, airplane mode. The browser test ED-03 went offline only after the list was read, so it could not see it
- State: fixed
- Fix: BookingStore keeps the last copy per account on the phone and removes it at sign-out; a slow answer keeps the list; the empty page says that the trips could not be read
- Tested again: qa_fixes_test.dart (3 tests), Android AN-03

## B-25 Digits of the email code are lost or mixed when typed fast

- Severity: medium
- Where: Sign-up code, recovery code
- Steps: Type six digits quickly, or on a slow device
- Expected: The six digits as typed
- Seen: 10 of 27 codes came out wrong, for example 421826 became 421806. The server then says the code is invalid
- Cause: Six separate fields; the next digit arrives before the focus has moved
- Found by: ACC-02 failed twice when the PC was busy and passed alone
- State: fixed
- Fix: CodeBoxes in lib/features/authentication/code_boxes.dart: one real field drawn as six boxes, also for the code suggested by the phone
- Tested again: ACC-09: 0 of 27 wrong at normal, 6 times and 12 times slower speed; qa_fixes_test.dart

## B-26 "Nothing was booked" although the booking was saved

- Severity: medium
- Where: Reserve seats, private request, cancel, publish a trip
- Steps: The server saves the booking and the connection breaks before the answer
- Expected: The app shows the booking, or says that it is not certain
- Seen: "Can’t reach JordanSide. Nothing was booked." A second press could book twice. The same words for a private request that the guide has
- Cause: A lost connection was treated as "never sent"; only a missing answer was checked again
- Found by: Independent audit (AUDIT.md)
- State: fixed
- Fix: BookingStore reads the list again after a lost connection: found means booked, not found means not booked, not readable means not certain
- Tested again: GP-01, GP-02, five tests in qa_fixes_test.dart

## B-27 After a failed booking the message still lies on Reserve

- Severity: medium
- Where: Pages with a fixed button
- Steps: Book without a connection, press Reserve again
- Expected: The button can be pressed
- Seen: The press does nothing until the message goes away
- Cause: The fix of B-08 was only on the sign-up pages
- Found by: Independent audit (AUDIT.md)
- State: fixed
- Fix: jsMessage in js_components.dart measures the fixed bar of the page; used for errors on booking, cancelling, requests, cooks and rides
- Tested again: GP-03, qa_fixes_test.dart

## B-28 The saved bookings stay on the device after Log out

- Severity: medium
- Where: Account
- Steps: Log out, look at the stored data; or sign in as another person
- Expected: Nothing stays
- Seen: The copy of B-24 stayed. The app did not show it to the other person
- Cause: The copy was only removed when the bookings were opened as a guest
- Found by: Independent audit (AUDIT.md)
- State: fixed
- Fix: BookingStore.forgetCopies at Log out and when another account signs in
- Tested again: GP-04, qa_fixes_test.dart

## B-29 Home says that there are no trips when the server is silent

- Severity: low
- Where: Home
- Steps: Open Home, the server does not answer for 12 seconds
- Expected: An error with Try again
- Seen: "Local trips from approved guides and hosts will appear here"
- Cause: Home knew only the reason offline
- Found by: Independent audit (AUDIT.md)
- State: fixed
- Fix: Home also knows timeout and auth
- Tested again: AU-15

## B-30 "No refund" is already chosen

- Severity: low
- Where: Admin: Disputes
- Steps: Write a note, press Resolve
- Expected: The admin has to choose
- Seen: The dispute closes without a refund
- Cause: A default value
- Found by: Independent audit (AUDIT.md)
- State: fixed
- Fix: No choice at the start, Resolve is off until there is one
- Tested again: E2E-BK-09

## B-31 Several sentences of the server are in English

- Severity: low
- Where: Notifications in Arabic
- Steps: Arabic app, a guide accepts a request
- Expected: Arabic
- Seen: "… was accepted by the guide."
- Cause: Only one sentence had a translation
- Found by: Independent audit (AUDIT.md)
- State: fixed
- Fix: All sentences that the server writes for app users are translated, names stay as written
- Tested again: qa_fixes_test.dart

## B-32 The price of a service is for one person and the page does not say it

- Severity: low
- Where: Booking details
- Steps: 3 seats and lunch at JOD 7
- Expected: 3 × JOD 7, 21
- Seen: 7, and a total that does not add up
- Cause: The line showed the unit price
- Found by: Independent audit (AUDIT.md)
- State: fixed
- Fix: The line shows 3 × JOD 7 and the sum
- Tested again: Seen in GP-01_cancelled.jpg of the first run

## B-33 A code pasted over a half written code is mixed; a sentence with another number before the code takes the wrong digits

- Severity: low
- Where: Email code
- Steps: Type 27, paste 314159
- Expected: 314159
- Seen: 273141
- Cause: The paste was added to the typed digits
- Found by: Independent audit (AUDIT.md)
- State: fixed
- Fix: CodeBoxes.next and digitsOf
- Tested again: qa_fixes_test.dart

## B-34 Text in a field is lost when the field scrolls out of view

- Severity: low
- Where: Web version with a screen reader
- Steps: New activity, type, scroll down and up
- Expected: The text stays
- Seen: The text is gone. Without the screen reader layer it stays
- Cause: Looks like a problem of Flutter on the web; not proven
- Found by: Independent audit (AUDIT.md)
- State: open, web with a screen reader only
- Tested again: AU-19

