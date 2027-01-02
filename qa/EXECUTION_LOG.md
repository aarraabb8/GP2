# Execution log

Times in UTC, newest result of each case.

| Time | Case | Result | Seconds |
|---|---|---|---|
| 2027-01-02T05:37:19 | DM-01 A tourist books a sample trip: a declined test card books nothing, the working one confirms it | PASS | 14 |
| 2027-01-02T05:37:33 | DM-02 Guide: every tab opens with content and no error | PASS | 9 |
| 2027-01-02T05:37:42 | DM-03 Home cook: every tab opens with content and no error | PASS | 10 |
| 2027-01-02T05:37:52 | DM-04 Transport provider: every tab opens with content and no error | PASS | 9 |
| 2027-01-02T07:14:51 | GP-01 The booking is saved but the connection breaks before the answer: the app shows the booking | PASS | 17 |
| 2027-01-02T07:15:07 | GP-02 A private request arrives but the answer is lost: the app never says "not sent" | PASS | 16 |
| 2027-01-02T07:15:23 | GP-03 A failed booking: the message does not lie on Reserve, which can be pressed at once | PASS | 12 |
| 2027-01-02T07:15:35 | GP-04 After Log out no booking stays on the device | PASS | 14 |
| 2027-01-02T07:15:49 | GP-05 A cook adds a dish, changes its price, pauses it and takes a day off | PASS | 16 |
| 2027-01-02T07:16:23 | E2E-BK-01 A guide publishes a trip, it waits for the admin, nobody sees it before | PASS | 38 |
| 2027-01-02T07:17:01 | E2E-BK-02 The admin approves the trip and the guide is told | PASS | 5 |
| 2027-01-02T07:17:07 | E2E-BK-03 A traveller books seats; the seat count, the guide and the admin all show it | PASS | 20 |
| 2027-01-02T07:17:27 | E2E-BK-04 The last seat: a second traveller can take 1 seat, not 2 | PASS | 7 |
| 2027-01-02T07:17:34 | E2E-BK-05 Messages between the traveller and the guide of the booking | PASS | 17 |
| 2027-01-02T07:17:51 | E2E-BK-06 The traveller cancels: fee, status, freed seats, guide and admin | PASS | 11 |
| 2027-01-02T07:18:02 | E2E-BK-07 Check-in: the code shows one day before, a wrong code is refused, the right one marks the guest present | PASS | 15 |
| 2027-01-02T07:18:17 | E2E-BK-08 After the trip: completed, points, review, rating of the guide | PASS | 8 |
| 2027-01-02T07:18:25 | E2E-BK-09 Complaint: the traveller sends it, the admin resolves it with a refund, the traveller is told | PASS | 21 |
| 2027-01-02T07:18:46 | E2E-BK-10 Private guide: request, the guide accepts, the traveller sees it | PASS | 25 |
| 2027-01-02T07:19:11 | E2E-BK-11 Private guide: the guide declines with a reason, the traveller reads it | PASS | 26 |
| 2027-01-02T07:19:37 | FX-01 Guides’ trips: the nearest trip is first (B-01) | PASS | 11 |
| 2027-01-02T07:19:39 | ACC-01 Sign-up: empty form, bad email, weak password, two different passwords are refused with a reason | PASS | 8 |
| 2027-01-02T07:19:47 | ACC-02 Sign-up: wrong code refused, right code accepted, three welcome steps, Home with the name | PASS | 18 |
| 2027-01-02T07:19:48 | FX-02 Places: A to Z (B-02) | PASS | 10 |
| 2027-01-02T07:19:58 | FX-03 Guide: a finished trip still says who came, and is in the income (B-07) | PASS | 13 |
| 2027-01-02T07:20:05 | ACC-03 Log in: wrong password, unknown email, then the right one | PASS | 10 |
| 2027-01-02T07:20:12 | FX-04 Notifications in Arabic: the review reminder is in Arabic (B-10) | PASS | 15 |
| 2027-01-02T07:20:15 | ACC-04 Change password, old one stops working, log out | PASS | 20 |
| 2027-01-02T07:20:27 | FX-05 Admin: a waiting trip has a number in the menu, a box on Overview, and is first in Listings; a hidden trip says who hid it (B-06, B-12) | PASS | 7 |
| 2027-01-02T07:20:33 | FX-06 Empty names in sign-up have words, feedback with an ended session says sign in (B-09, B-16) | PASS | 15 |
| 2027-01-02T07:20:34 | ACC-05 Forgot password: code by email, new password | PASS | 17 |
| 2027-01-02T07:20:48 | ED-01 Reserve pressed twice very fast makes one booking | PASS | 15 |
| 2027-01-02T07:20:51 | ACC-06 Edit profile: name and phone are saved on the server | PASS | 12 |
| 2027-01-02T07:21:03 | ACC-07 A traveller applies as a guide: three steps, documents, request in the database | PASS | 21 |
| 2027-01-02T07:21:04 | ED-02 The internet goes off while booking: no false success, no booking, works again after | PASS | 24 |
| 2027-01-02T07:21:24 | ACC-08 The admin reads the documents and approves; the traveller becomes a guide and can publish | PASS | 17 |
| 2027-01-02T07:21:28 | ED-03 The internet goes off while the app is open: bookings and places still readable, clear message (a cold start offline is AN-03) | PASS | 17 |
| 2027-01-02T07:21:41 | ACC-09 The code from the email can be pasted, and reads from left to right in Arabic | PASS | 15 |
| 2027-01-02T07:21:45 | ED-04 Slow server (4 seconds an answer): a sign of waiting shows and the button cannot be pressed again | PASS | 15 |
| 2027-01-02T07:21:56 | E2E-CK-01 Food order: sent, accepted, made ready, delivered, both sides agree | PASS | 65 |
| 2027-01-02T07:22:01 | ED-05 Two travellers want the last seat at the same moment: one gets it, the other is told | PASS | 24 |
| 2027-01-02T07:22:25 | ED-06 Hostile and very long text in a request: stored as text, shown as text, does not break the page | PASS | 13 |
| 2027-01-02T07:22:38 | ED-07 The session ends on the server: the app says so and never shows a false result | PASS | 10 |
| 2027-01-02T07:22:48 | ED-08 Refresh in the middle of a form and the back key of the browser | PASS | 12 |
| 2027-01-02T07:23:00 | ED-09 The server never answers a booking: after a reasonable time the person is told | PASS | 23 |
| 2027-01-02T07:23:01 | E2E-CK-02 Food order: the traveller cancels before the answer | PASS | 15 |
| 2027-01-02T07:23:16 | E2E-CK-03 Food order: the cook declines with a reason, the traveller reads it | PASS | 26 |
| 2027-01-02T07:23:42 | E2E-RD-01 Ride: compare, request, the company accepts with driver and plate, the traveller sees them | PASS | 25 |
| 2027-01-02T07:23:58 | PL-01 Plan: build, remove a stop, save, open, delete, bring back | PASS | 24 |
| 2027-01-02T07:24:06 | E2E-RD-02 After the ride: the company finishes it, the traveller reports a problem, then confirms | PASS | 23 |
| 2027-01-02T07:24:23 | PL-02 Trip assistant answers questions in English and Arabic, and refuses what it cannot know | PASS | 24 |
| 2027-01-02T07:24:29 | E2E-RD-03 The traveller asks for a ride and cancels it: the company is told and the address is deleted | PASS | 13 |
| 2027-01-02T07:24:42 | E2E-AC-01 Activity: join with 2 people, the group sees it, leave, the places are free again | PASS | 12 |
| 2027-01-02T07:24:47 | FB-01 Feedback: too short is refused, a real one is saved and the admin sees it | PASS | 16 |
| 2027-01-02T07:24:54 | E2E-EX-01 Experience request: write, offer from a cook, choose the offer, both see the phone | PASS | 30 |
| 2027-01-02T07:25:03 | SG-01 Suggest a place: all steps, saved, listed for the person, seen by the admin | PASS | 19 |
| 2027-01-02T07:25:22 | NT-01 Notifications: opening one marks it read on the server | PASS | 12 |
| 2027-01-02T07:25:25 | AD-01 Only an admin gets in: a traveller account is refused | PASS | 6 |
| 2027-01-02T07:25:31 | AD-02 Reward: add, traveller buys it with points, code checked once, second use refused | PASS | 21 |
| 2027-01-02T07:25:33 | SV-01 Save a place with the heart, see it in Saved places, remove it | PASS | 15 |
| 2027-01-02T07:25:52 | ED-10 Cancelling without internet: it says that this is not certain and to look first, never "too late" or "cancelled"; works when the internet is back | PASS | 35 |
| 2027-01-02T07:25:53 | AD-03 A group registers in the app, the admin approves, it adds an activity, approved, a guest sees it | PASS | 47 |
| 2027-01-02T07:26:40 | AD-04 Change a rule, it is saved and written in the audit log; a value out of range is refused | PASS | 13 |
| 2027-01-02T07:26:44 | GP-07 The admin hides a review with a reason, the guide page no longer shows it, then restores it | PASS | 9 |
| 2027-01-02T07:26:53 | AD-05 Message to a guide arrives in the app | PASS | 13 |
| 2027-01-02T07:26:59 | GP-06 A transport company pauses an offer, a traveller no longer sees it, and marks a day off | PASS | 18 |
| 2027-01-02T07:27:06 | AD-06 Suspend a guide: their trips disappear for guests; restore brings them back | PASS | 8 |
| 2027-01-02T07:27:14 | AD-07 Every admin page opens in Arabic without errors and without English left overs | PASS | 30 |
| 2027-01-02T07:30:33 | AN-01 The app opens as a guest and the five tabs work | PASS | 63 |
| 2027-01-02T07:31:37 | AN-02 Sign in, book a seat, restart the app: the booking is there and in the database | PASS | 60 |
| 2027-01-02T07:32:36 | AN-03 Opened without internet: the bookings of the last time show, and a line says the list can be old | PASS | 63 |
| 2027-01-02T07:33:39 | AN-04 Back key of the phone: from an inner page to the page before, the app does not close | PASS | 32 |

## The explorer (presses every control it finds)

| Run | Screens | Presses |
|---|---|---|
| admin_overview | 0 | 36 |
| cook.amman | 13 | 77 |
| demo_cook | 4 | 29 |
| demo_driver | 5 | 35 |
| demo_guide | 5 | 31 |
| demo_tourist | 10 | 131 |
| d_book | 14 | 63 |
| d_guide | 21 | 75 |
| d_places | 11 | 208 |
| d_plan | 11 | 127 |
| d_rides | 8 | 70 |
| d_stamps | 18 | 106 |
| group.khutwa | 10 | 75 |
| guest | 13 | 131 |
| guide.petra | 22 | 72 |
| ride.zaytouna | 10 | 89 |
| t_account | 16 | 104 |
| t_tabs | 36 | 521 |
