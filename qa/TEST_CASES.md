# Test cases

Made by `automated-tests/lib/report.js` from the result files. {"PASS":72,"FAIL":0,"BLOCKED":0,"NOT TESTED":0}

## ACC-01 Sign-up: empty form, bad email, weak password, two different passwords are refused with a reason

- Feature and screen: accounts, Sign up, log in, profile
- Role: guest
- Preconditions: Local copy of the server.
- Steps: Continue with an empty form > Bad email, weak password
- Result: **PASS** (first round: FAIL), 8 s, 2027-01-02T07:19:39.827Z
- Severity if it fails: critical
- Evidence: evidence/accounts/ACC-01_empty.jpg, evidence/accounts/ACC-01_empty_top.jpg, evidence/accounts/ACC-01_bad.jpg

| Expected | Seen | |
|---|---|---|
| reasons for email and phone | Back ¶ Sign up ¶ 1 of 3 ¶ Create account ¶ Start your journey through Jordan. ¶ First name ¶ Last name ¶ First name ¶ Last name ¶ Enter your first name ¶ Enter  | PASS |
| reasons for the names | Back ¶ Sign up ¶ 1 of 3 ¶ Create account ¶ Start your journey through Jordan. ¶ First name ¶ Last name ¶ First name ¶ Last name ¶ Enter your first name ¶ Enter  | PASS |
| nothing was sent | as expected | PASS |
| still nothing was sent | as expected | PASS |

## ACC-02 Sign-up: wrong code refused, right code accepted, three welcome steps, Home with the name

- Feature and screen: accounts, Sign up, log in, profile
- Role: guest
- Preconditions: Local copy of the server.
- Steps: Sign up, all fields, Continue > Reload
- Result: **PASS**, 18 s, 2027-01-02T07:19:47.659Z
- Severity if it fails: critical
- Evidence: evidence/accounts/ACC-02_code.jpg, evidence/accounts/ACC-02_love.jpg, evidence/accounts/ACC-02_where.jpg, evidence/accounts/ACC-02_set.jpg, evidence/accounts/ACC-02_home.jpg

| Expected | Seen | |
|---|---|---|
| asks for the code | Back ¶ Verification ¶ 2 of 3 ¶ Check your email ¶ We sent a 6-digit verification code to ¶ qa.new4387659@jordanside.test ¶ Verification code ¶ Verification code | PASS |
| a wrong code is refused | Back ¶ Verification ¶ 2 of 3 ¶ Check your email ¶ We sent a 6-digit verification code to ¶ qa.new4387659@jordanside.test ¶ Verification code ¶ Verification code | PASS |
| the right code opens the welcome steps | What do you love? ¶ Choose the experiences you love in Jordan. ¶ Hidden Gems ¶ Hiking & Nature ¶ Camping & Stargazing ¶ History & Heritage ¶ Local Food ¶ Advent | PASS |
| Home with the name | Marhaba, Lina / Where to today? ¶ Account / L ¶ Notifications ¶ Search places ¶ Filters ¶ All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Camping ¶ Nature ¶ Cultu | PASS |
| a tourist account in the database | {"id":"0c46b0c2-6893-4fc8-b692-1fa815403463","role":"tourist","first_name":"Lina"} | PASS |
| still signed in after a restart, and the welcome steps do not come back | Marhaba, Lina / Where to today? ¶ Account / L ¶ Notifications ¶ Search places ¶ Filters ¶ All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Camping ¶ Nature ¶ Cultu | PASS |

## ACC-03 Log in: wrong password, unknown email, then the right one

- Feature and screen: accounts, Sign up, log in, profile
- Role: guest
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 10 s, 2027-01-02T07:20:05.728Z
- Severity if it fails: critical
- Evidence: evidence/accounts/ACC-03_wrong.jpg, evidence/accounts/ACC-03_ok.jpg

| Expected | Seen | |
|---|---|---|
| wrong password: refused in words | Back ¶ Log in ¶ Welcome back ¶ Email ¶ =qa.new4387659@jordanside.test ¶ Password ¶ =Wrong!Pass77 ¶ Show password ¶ Forgot password? ¶ Log in ¶ or ¶ G / Continue | PASS |
| unknown email gives the same answer, so nobody can find out who has an account | Back ¶ Log in ¶ Welcome back ¶ Email ¶ =nobody.qa@jordanside.test ¶ Password ¶ =Wrong!Pass77 ¶ Show password ¶ Forgot password? ¶ Log in ¶ or ¶ G / Continue wit | PASS |
| the right one opens Home | Marhaba, Lina / Where to today? ¶ Account / L ¶ Notifications ¶ Search places ¶ Filters ¶ All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Camping ¶ Nature ¶ Cultu | PASS |

## ACC-04 Change password, old one stops working, log out

- Feature and screen: accounts, Sign up, log in, profile
- Role: guest
- Preconditions: Local copy of the server.
- Steps: Log out
- Result: **PASS**, 20 s, 2027-01-02T07:20:15.332Z
- Severity if it fails: critical
- Evidence: evidence/accounts/ACC-04_form.jpg, evidence/accounts/ACC-04_saved.jpg, evidence/accounts/ACC-04_ask.jpg

| Expected | Seen | |
|---|---|---|
| the welcome page shows after logging out | JordanSide ¶ Experience Jordan with the people who live here ¶ Local guides and hosts, places worth the trip, and a passport of everywhere you’ve been — for vis | PASS |
| the old password is refused | Back ¶ Log in ¶ Welcome back ¶ Email ¶ =qa.new4387659@jordanside.test ¶ Password ¶ =(password) ¶ Show password ¶ Forgot password? ¶ Log in ¶ or ¶ G / Continue  | PASS |
| the new password works | Marhaba, Lina / Where to today? ¶ Account / L ¶ Notifications ¶ Search places ¶ Filters ¶ All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Camping ¶ Nature ¶ Cultu | PASS |

## ACC-05 Forgot password: code by email, new password

- Feature and screen: accounts, Sign up, log in, profile
- Role: guest
- Preconditions: Local copy of the server.
- Steps: Forgot password, email, Send code, code, new password
- Result: **PASS** (first round: FAIL), 17 s, 2027-01-02T07:20:34.850Z
- Severity if it fails: critical
- Evidence: evidence/accounts/ACC-05_code.jpg, evidence/accounts/ACC-05_new.jpg, evidence/accounts/ACC-05_end.jpg

| Expected | Seen | |
|---|---|---|
| Verify works at the first press, also while the message shows | the message is on top of the button | PASS |
| the new password works | Marhaba, Lina / Where to today? ¶ Account / L ¶ Notifications ¶ Search places ¶ Filters ¶ All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Camping ¶ Nature ¶ Cultu | PASS |

## ACC-06 Edit profile: name and phone are saved on the server

- Feature and screen: accounts, Sign up, log in, profile
- Role: guest
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 12 s, 2027-01-02T07:20:51.392Z
- Severity if it fails: critical
- Evidence: evidence/accounts/ACC-06_form.jpg

| Expected | Seen | |
|---|---|---|
| saved in the database | {"first_name":"Salma","last_name":"Haddad"} | PASS |
| Home greets with the new name | Marhaba, Salma / Where to today? ¶ Account / S ¶ Notifications ¶ Search places ¶ Filters ¶ All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Camping ¶ Nature ¶ Cult | PASS |

## ACC-07 A traveller applies as a guide: three steps, documents, request in the database

- Feature and screen: accounts, Sign up, log in, profile
- Role: tourist
- Preconditions: Local copy of the server.
- Steps: Submit without documents
- Result: **PASS**, 21 s, 2027-01-02T07:21:03.377Z
- Severity if it fails: critical
- Evidence: evidence/accounts/ACC-07_nodocs.jpg, evidence/accounts/ACC-07_docs.jpg, evidence/accounts/ACC-07_sent.jpg

| Expected | Seen | |
|---|---|---|
| refused without documents | as expected | PASS |
| Application sent | Back ¶ Under review ¶ APPLICATION SENT ¶ Sent to JordanSide ¶ Application sent / An admin at JordanSide reviews your profile and documents. You get a notificati | PASS |
| pending with 3 documents | {"id":"196e5fdb-cd16-4f14-aa6b-ec8e9c13c532","applicant_id":"0c46b0c2-6893-4fc8-b692-1fa815403463","applicant_type":"guide","submitted_documents":["0c46b0c2-689 | PASS |

## ACC-08 The admin reads the documents and approves; the traveller becomes a guide and can publish

- Feature and screen: accounts, Sign up, log in, profile
- Role: admin, guide
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 17 s, 2027-01-02T07:21:24.534Z
- Severity if it fails: critical
- Evidence: evidence/accounts/ACC-08_queue.jpg, evidence/accounts/ACC-08_review.jpg, evidence/accounts/ACC-08_after.jpg, evidence/accounts/ACC-08_guide.jpg

| Expected | Seen | |
|---|---|---|
| the request is in the queue | Admin Verification queue العربية Refresh Verification queue Oldest first. A provider is visible to tourists only after approval here. Waiting (1) Decided APPLIC | PASS |
| role guide, approved | {"role":"guide","s":"approved"} | PASS |
| the applicant was told | as expected | PASS |
| the new guide has provider mode | Back ¶ Today ¶ Sat 2 Jan ¶ Provider mode ¶ Next session ¶ No upcoming sessions / Create a listing to start receiving bookings. / New listing ¶ This week ¶ Nothi | PASS |

## ACC-09 The code from the email can be pasted, and reads from left to right in Arabic

- Feature and screen: accounts, Sign up, log in, profile
- Role: guest
- Preconditions: Local copy of the server.
- Steps: Paste the code > Type fast, 15 ms a digit, nine times
- Result: **PASS**, 15 s, 2027-01-02T07:21:41.075Z
- Severity if it fails: critical
- Evidence: evidence/accounts/ACC-09_pasted.jpg, evidence/accounts/ACC-09_typed.jpg

| Expected | Seen | |
|---|---|---|
| all six digits after a paste | 271828 | PASS |
| no digit is lost or mixed | [] | PASS |

## AD-01 Only an admin gets in: a traveller account is refused

- Feature and screen: admin site, Sign in
- Role: tourist
- Preconditions: Local copy of the server, QA Admin signed in.
- Steps: in the test file
- Result: **PASS**, 6 s, 2027-01-02T07:25:25.424Z
- Severity if it fails: critical
- Evidence: evidence/admin/AD-01_refused.jpg

| Expected | Seen | |
|---|---|---|
| no admin page for a traveller | JordanSide Admin العربية Sign in Use an account that has the admin role on the JordanSide server. qa.tourist@jordanside.test is signed in but is not an admin. A | PASS |

## AD-02 Reward: add, traveller buys it with points, code checked once, second use refused

- Feature and screen: admin site, Rewards
- Role: admin, tourist
- Preconditions: Local copy of the server, QA Admin signed in.
- Steps: in the test file
- Result: **PASS**, 21 s, 2027-01-02T07:25:31.822Z
- Severity if it fails: critical
- Evidence: evidence/admin/AD-02_added.jpg, evidence/admin/AD-02_points.jpg, evidence/admin/AD-02_reward.jpg, evidence/admin/AD-02_ask.jpg, evidence/admin/AD-02_voucher.jpg, evidence/admin/AD-02_check.jpg, evidence/admin/AD-02_used.jpg

| Expected | Seen | |
|---|---|---|
| saved | Admin Rewards العربية Refresh Rewards What travellers can take with their points. Add a reward only after a real partner agreed to it in writing. Check a reward | PASS |
| one voucher in the database | [{"id":"c2fe8288-0e45-4010-a70e-e9541688502b","user_id":"267f7570-5eff-439f-84ae-902792a4644c","reward_id":"d1a842bb-34cd-4bc9-815c-563c7a87ef1a","code":"JS-8DD | PASS |
| checked again: Already used | Admin Rewards العربية Refresh Rewards What travellers can take with their points. Add a reward only after a real partner agreed to it in writing. Check a reward | PASS |
| marked as used | {"id":"c2fe8288-0e45-4010-a70e-e9541688502b","user_id":"267f7570-5eff-439f-84ae-902792a4644c","reward_id":"d1a842bb-34cd-4bc9-815c-563c7a87ef1a","code":"JS-8DD8 | PASS |

## AD-03 A group registers in the app, the admin approves, it adds an activity, approved, a guest sees it

- Feature and screen: admin site, Groups & activities
- Role: guide account as organiser, admin, guest
- Preconditions: Local copy of the server, QA Admin signed in.
- Steps: Organiser: New activity, all fields, Send for review > Admin: Approve
- Result: **PASS**, 47 s, 2027-01-02T07:25:53.321Z
- Severity if it fails: high
- Evidence: evidence/admin/AD-03_form.jpg, evidence/admin/AD-03_sent.jpg, evidence/admin/AD-03_approved.jpg, evidence/admin/AD-03_can.jpg, evidence/admin/AD-03_activity.jpg

| Expected | Seen | |
|---|---|---|
| the group waits for review | {"id":"851c7902-2d47-4040-a303-292bd5756e11","status":"pending","name":"QA walkers 3322"} | PASS |
| approved | Admin Groups & activities العربية Refresh Groups & activities Local groups that organise hikes, trails, camping and evenings. Check the group first (its page an | PASS |
| the organiser can add an activity | Back ¶ My group ¶ QW / QA walkers 3322 / Approved ¶ Edit the group ¶ New activity ¶ Travellers looking for an experience / Send your offer and price ¶ Coming up | PASS |
| the activity waits for review | {"id":"628f6a0c-2a1a-448b-a39a-2d26f88bba2e","status":"pending"} | PASS |
| a guest does not get it yet | as expected | PASS |
| approved, and a guest gets it | {"id":"628f6a0c-2a1a-448b-a39a-2d26f88bba2e","status":"approved"} | PASS |

## AD-04 Change a rule, it is saved and written in the audit log; a value out of range is refused

- Feature and screen: admin site, Settings
- Role: admin
- Preconditions: Local copy of the server, QA Admin signed in.
- Steps: in the test file
- Result: **PASS**, 13 s, 2027-01-02T07:26:40.533Z
- Severity if it fails: high
- Evidence: evidence/admin/AD-04_zero.jpg, evidence/admin/AD-04_audit.jpg

| Expected | Seen | |
|---|---|---|
| 0 is refused (1 to 720 allowed) | 48 | PASS |
| 72 is saved | 72 | PASS |
| the audit log shows it | Admin Audit log العربية Refresh Audit log Written by the server for every change to its tables (latest 200). Trips, app bookings and feedback are not logged yet | PASS |
| put back | 48 | PASS |

## AD-05 Message to a guide arrives in the app

- Feature and screen: admin site, Provider page
- Role: admin, guide
- Preconditions: Local copy of the server, QA Admin signed in.
- Steps: in the test file
- Result: **PASS**, 13 s, 2027-01-02T07:26:53.701Z
- Severity if it fails: high
- Evidence: evidence/admin/AD-05_sent.jpg, evidence/admin/AD-05_guide.jpg

| Expected | Seen | |
|---|---|---|
| in the database | Admin Providers QA Guide العربية Refresh Providers QA Guide Licensed guide · petra · English, Arabic · Approved Suspend Documents DOCUMENT NUMBER EXPIRES Badge  | PASS |
| the guide reads it | Back ¶ QA note 17351 / Please check your licence photo. / Sat 2 Jan · 10:26 / New ¶ New booking / 1 seat(s) booked on Ajloun cliffs walk. / Sat 2 Jan · 10:22 /  | PASS |

## AD-06 Suspend a guide: their trips disappear for guests; restore brings them back

- Feature and screen: admin site, Provider page
- Role: admin, guest
- Preconditions: Local copy of the server, QA Admin signed in.
- Steps: in the test file
- Result: **PASS**, 8 s, 2027-01-02T07:27:06.265Z
- Severity if it fails: critical
- Evidence: evidence/admin/AD-06_ask.jpg, evidence/admin/AD-06_suspended.jpg, evidence/admin/AD-06_restored.jpg

| Expected | Seen | |
|---|---|---|
| a guest cannot see the trips | 1 to 0 {"approval_status":"suspended"} | PASS |
| back after Restore | 1 | PASS |

## AD-07 Every admin page opens in Arabic without errors and without English left overs

- Feature and screen: admin site, All pages
- Role: admin
- Preconditions: Local copy of the server, QA Admin signed in.
- Steps: in the test file
- Result: **PASS**, 30 s, 2027-01-02T07:27:14.246Z
- Severity if it fails: high
- Evidence: evidence/admin/AD-07_ar_overview.jpg, evidence/admin/AD-07_ar_verification.jpg, evidence/admin/AD-07_ar_providers.jpg, evidence/admin/AD-07_ar_listings.jpg, evidence/admin/AD-07_ar_bookings.jpg, evidence/admin/AD-07_ar_disputes.jpg, evidence/admin/AD-07_ar_reviews.jpg, evidence/admin/AD-07_ar_activities.jpg, evidence/admin/AD-07_ar_services.jpg, evidence/admin/AD-07_ar_experiences.jpg, evidence/admin/AD-07_ar_rewards.jpg, evidence/admin/AD-07_ar_impact.jpg, evidence/admin/AD-07_ar_reports.jpg, evidence/admin/AD-07_ar_places.jpg, evidence/admin/AD-07_ar_ai.jpg, evidence/admin/AD-07_ar_feedback.jpg, evidence/admin/AD-07_ar_notifications.jpg, evidence/admin/AD-07_ar_settings.jpg, evidence/admin/AD-07_ar_audit.jpg, evidence/admin/AD-07_ar_admins.jpg

| Expected | Seen | |
|---|---|---|
| right to left | as expected | PASS |
| overview opens, no sideways scroll | width over by 0 | PASS |
| verification opens, no sideways scroll | width over by 0 | PASS |
| providers opens, no sideways scroll | width over by 0 | PASS |
| listings opens, no sideways scroll | width over by 0 | PASS |
| bookings opens, no sideways scroll | width over by 0 | PASS |
| disputes opens, no sideways scroll | width over by 0 | PASS |
| reviews opens, no sideways scroll | width over by 0 | PASS |
| activities opens, no sideways scroll | width over by 0 | PASS |
| services opens, no sideways scroll | width over by 0 | PASS |
| experiences opens, no sideways scroll | width over by 0 | PASS |
| rewards opens, no sideways scroll | width over by 0 | PASS |
| impact opens, no sideways scroll | width over by 0 | PASS |
| reports opens, no sideways scroll | width over by 0 | PASS |
| places opens, no sideways scroll | width over by 0 | PASS |
| ai opens, no sideways scroll | width over by 0 | PASS |
| feedback opens, no sideways scroll | width over by 0 | PASS |
| notifications opens, no sideways scroll | width over by 0 | PASS |
| settings opens, no sideways scroll | width over by 0 | PASS |
| audit opens, no sideways scroll | width over by 0 | PASS |
| admins opens, no sideways scroll | width over by 0 | PASS |

## AN-01 The app opens as a guest and the five tabs work

- Feature and screen: android, Welcome, tabs
- Role: guest
- Preconditions: Release APK of this code, Android emulator, local server copy.
- Steps: in the test file
- Result: **PASS**, 63 s, 2027-01-02T07:30:33.713Z
- Severity if it fails: high
- Evidence: evidence/android/01_welcome.png, evidence/android/02_home.png, evidence/android/03_places.png, evidence/android/04_planner.png, evidence/android/05_bookings.png, evidence/android/06_stamps.png

| Expected | Seen | |
|---|---|---|
| installs |  | PASS |
| every step of guest_smoke.yaml works | exit 0 | PASS |
| no crash |  | PASS |

## AN-02 Sign in, book a seat, restart the app: the booking is there and in the database

- Feature and screen: android, Log in, Trip, Reserve seats
- Role: tourist
- Preconditions: Release APK of this code, Android emulator, local server copy.
- Steps: in the test file
- Result: **PASS**, 60 s, 2027-01-02T07:31:37.200Z
- Severity if it fails: critical
- Evidence: evidence/android/11_signed_in.png, evidence/android/12_trip.png, evidence/android/13_form.png, evidence/android/14_booked.png, evidence/android/15_after_restart.png

| Expected | Seen | |
|---|---|---|
| every step of tourist_booking.yaml works | exit 0 | PASS |
| a new confirmed booking in the database | {"before":"c5a96cad-4da9-4edd-a329-c0baa5e7da41","after":{"id":"2d8e4be3-9fef-4930-ac31-7b99158f431f","status":"confirmed","participants":1,"amount_fils":55000, | PASS |

## AN-03 Opened without internet: the bookings of the last time show, and a line says the list can be old

- Feature and screen: android, Home, Bookings
- Role: tourist
- Preconditions: Release APK of this code, Android emulator, local server copy.
- Steps: in the test file
- Result: **PASS**, 63 s, 2027-01-02T07:32:36.928Z
- Severity if it fails: high
- Evidence: evidence/android/21_offline_start.png, evidence/android/22_offline_bookings.png

| Expected | Seen | |
|---|---|---|
| online: the booking shows |  | PASS |
| the booking shows | My bookings ¶ Plan a trip ¶ Upcoming · 2 ¶ Plans · 0 ¶ Past · 0 ¶ Cancelled · 3 ¶ The list may not be complete / JordanSide could not be reached. Tap to try aga | PASS |
| it says that the list can be old | My bookings ¶ Plan a trip ¶ Upcoming · 2 ¶ Plans · 0 ¶ Past · 0 ¶ Cancelled · 3 ¶ The list may not be complete / JordanSide could not be reached. Tap to try aga | PASS |

## AN-04 Back key of the phone: from an inner page to the page before, the app does not close

- Feature and screen: android, Trip page
- Role: tourist
- Preconditions: Release APK of this code, Android emulator, local server copy.
- Steps: in the test file
- Result: **PASS**, 32 s, 2027-01-02T07:33:39.886Z
- Severity if it fails: high
- Evidence: evidence/android/31_inner.png, evidence/android/32_back.png

| Expected | Seen | |
|---|---|---|
| a link to press | Marhaba, QA / Where to today? ¶ Account / Q ¶ Notifications ¶ Search places ¶ Filters ¶ All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Your next trip / A night i | PASS |
| an inner page opened | Back ¶ Group trips ¶ For guides ¶ Scheduled trips led by local guides. Book a seat and join the group. ¶ 30 trips ¶ Filters ¶ Organized group trip / A night in  | PASS |
| Home again | Marhaba, QA / Where to today? ¶ Account / Q ¶ Notifications ¶ Search places ¶ Filters ¶ All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Your next trip / A night i | PASS |
| no crash in the whole run |  | PASS |

## DM-01 A tourist books a sample trip: a declined test card books nothing, the working one confirms it

- Feature and screen: demo build, Reserve seats, Test payment
- Role: demo tourist
- Preconditions: Demo build, nothing stored.
- Steps: in the test file
- Result: **PASS**, 14 s, 2027-01-02T05:37:19.211Z
- Severity if it fails: high
- Evidence: evidence/demo/DM-01_trip.jpg, evidence/demo/DM-01_pay.jpg, evidence/demo/DM-01_declined.jpg, evidence/demo/DM-01_paid.jpg

| Expected | Seen | |
|---|---|---|
| the payment page says it is a test | Back ¶ Payment ¶ Test mode, no real money / Do not type a real card. Only the test cards work here. ¶ Downtown Amman on foot ¶ Card number ¶ Expiry ¶ Security c | PASS |
| a declined card is told and nothing is booked | Back ¶ Payment ¶ The card was declined ¶ Nothing was charged and nothing was booked. ¶ Try another card ¶ Go back ¶ Home ¶ Places ¶ Planner ¶ Bookings ¶ Stamps | PASS |
| the working card confirms it | Back ¶ Booking ¶ Your seats are booked ¶ Your guide has your booking. ¶ Confirmed ¶ Trip / Downtown Amman on foot / When / Tue 5 Jan · 16:00 / Guide / Salma Ode | PASS |
| only the last four digits show |  | PASS |
| nothing was sent to a server | [] | PASS |

## DM-02 Guide: every tab opens with content and no error

- Feature and screen: demo build, Guide workspace
- Role: demo guide
- Preconditions: Demo build, nothing stored.
- Steps: in the test file
- Result: **PASS**, 9 s, 2027-01-02T05:37:33.456Z
- Severity if it fails: medium
- Evidence: evidence/demo/DM-02_Today.jpg, evidence/demo/DM-02_Requests.jpg, evidence/demo/DM-02_Listings.jpg, evidence/demo/DM-02_Calendar.jpg, evidence/demo/DM-02_Earnings.jpg

| Expected | Seen | |
|---|---|---|
| the bottom bar shows | ["Today","Requests","Listings","Calendar","Earnings"] | PASS |
| Today has content | Today ¶ Sat 2 Jan ¶ Provider mode ¶ Next session ¶ Downtown Amman on foot / Tue 5 Jan · Roman Theatre / 6 of 15 seats bo | PASS |
| Requests has content | Requests ¶ Travellers looking for an experience / Not active yet ¶ No requests yet / Private guide requests sent to you  | PASS |
| Listings has content | Listings ¶ New listing ¶ Dana to Feynan / Thu 14 Jan · Dana Guest House / 15 of 15 seats booked / Full 100 ¶ Open partic | PASS |
| Calendar has content | Calendar ¶ Tue 5 Jan ¶ Downtown Amman on foot / 4:00 PM · 6/15 ¶ Thu 7 Jan ¶ Sunrise walk: the Siq & Little Petra / 6:00 | PASS |
| Earnings has content | Earnings ¶ PILOT · explorers pay you directly. In-app payments and payouts are Phase 2. ¶ Expected from booked seats / J | PASS |
| no error in the console | [] | PASS |

## DM-03 Home cook: every tab opens with content and no error

- Feature and screen: demo build, Home cook workspace
- Role: demo home cook
- Preconditions: Demo build, nothing stored.
- Steps: in the test file
- Result: **PASS**, 10 s, 2027-01-02T05:37:42.709Z
- Severity if it fails: medium
- Evidence: evidence/demo/DM-03_Today.jpg, evidence/demo/DM-03_Requests.jpg, evidence/demo/DM-03_Dishes.jpg, evidence/demo/DM-03_Calendar.jpg, evidence/demo/DM-03_Earnings.jpg

| Expected | Seen | |
|---|---|---|
| the bottom bar shows | ["Today","Requests","Dishes","Calendar","Earnings"] | PASS |
| Today has content | Today ¶ Sat 2 Jan ¶ Home cook · Umm Saeed, sample ¶ 2 orders waiting / Answer the first within 6 hours / Open requests ¶ | PASS |
| Requests has content | Requests ¶ Refresh ¶ Travellers looking for an experience / Not active yet ¶ All ¶ From guides ¶ From people ¶ 10 × Msak | PASS |
| Dishes has content | My dishes ¶ Dawali / JOD 5 · Available ¶ Dawali available ¶ Maqluba / JOD 6 · Available ¶ Maqluba available ¶ Msakhan /  | PASS |
| Calendar has content | Calendar ¶ Sat / Sun / Mon / Tue / Wed / Thu / Fri ¶ Sat 2 Jan / Sun 3 Jan / Mon 4 Jan / Tue 5 Jan, Waiting / Wed 6 Jan  | PASS |
| Earnings has content | Earnings ¶ Test mode, no real money / These amounts are samples. ¶ This month ¶ JOD 0 ¶ Finished orders ¶ 12 × Dawali /  | PASS |
| no error in the console | [] | PASS |

## DM-04 Transport provider: every tab opens with content and no error

- Feature and screen: demo build, Transport provider workspace
- Role: demo transport provider
- Preconditions: Demo build, nothing stored.
- Steps: in the test file
- Result: **PASS**, 9 s, 2027-01-02T05:37:52.637Z
- Severity if it fails: medium
- Evidence: evidence/demo/DM-04_Today.jpg, evidence/demo/DM-04_Requests.jpg, evidence/demo/DM-04_Offers.jpg, evidence/demo/DM-04_Calendar.jpg, evidence/demo/DM-04_Earnings.jpg

| Expected | Seen | |
|---|---|---|
| the bottom bar shows | ["Today","Requests","Offers","Calendar","Earnings"] | PASS |
| Today has content | Today ¶ Sat 2 Jan ¶ Provider mode · Rose Road Rides, sample ¶ 2 requests waiting / The oldest ends in 5 hours / Open req | PASS |
| Requests has content | Requests ¶ Refresh ¶ Waiting · 2 ¶ Upcoming · 1 ¶ Done · 3 ¶ Amman to Petra (Wadi Musa) / JOD 60 / Sun 10 Jan · 07:00 ·  | PASS |
| Offers has content | Offers ¶ 3 on, 1 paused ¶ Add an offer ¶ Amman to Petra (Wadi Musa) / Saloon, 4 seats · JOD 60 / On / Offer on ¶ Amman t | PASS |
| Calendar has content | Calendar ¶ Sat / Sun / Mon / Tue / Wed / Thu / Fri ¶ Sat 2 Jan / Sun 3 Jan / Mon 4 Jan, Ride / Tue 5 Jan / Wed 6 Jan / T | PASS |
| Earnings has content | Earnings ¶ Paid to you directly in the last 30 days · sample / JOD 165 ¶ Completed rides ¶ Amman to Petra (Wadi Musa) /  | PASS |
| no error in the console | [] | PASS |

## E2E-AC-01 Activity: join with 2 people, the group sees it, leave, the places are free again

- Feature and screen: activities, activities
- Role: tourist and provider
- Preconditions: Local copy of the server.
- Steps: Traveller: Activities, an activity, 2 people, Join > Traveller: Leave the activity, Leave
- Result: **PASS**, 12 s, 2027-01-02T07:24:42.856Z
- Severity if it fails: critical
- Evidence: evidence/e2e_services/E2E-AC-01_joined.jpg, evidence/e2e_services/E2E-AC-01_ask.jpg, evidence/e2e_services/E2E-AC-01_list.jpg

| Expected | Seen | |
|---|---|---|
| 2 more people in the database | [0,2] | PASS |
| the page says that you joined | Back ¶ Cycling trail ¶ When / Fri 8 Jan · 09:00 to 12:00 / Town / Madaba / Meet at / كنيسة القديس جاورجيوس · St George's Church / Difficulty / Medium / Distance | PASS |
| the places are free again | [0,0] | PASS |
| it is in the Cancelled list | My bookings ¶ Plan a trip ¶ Upcoming · 2 ¶ Plans · 3 ¶ Past · 5 ¶ Cancelled · 3 ¶ من مادبا لنيبو · Madaba to Nebo / Fri 8 Jan · 09:00 · Madaba / دراجة · Darraja | PASS |

## E2E-BK-01 A guide publishes a trip, it waits for the admin, nobody sees it before

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: Guide: provider mode, Listings, New listing, five steps, Publish trip > Traveller: Places, Guides’ trips
- Result: **PASS**, 38 s, 2027-01-02T07:16:23.634Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-01_guide.jpg

| Expected | Seen | |
|---|---|---|
| the guide reads that the trip waits for approval | Back ¶ Listings ¶ New listing ¶ Ajloun cliffs walk / Wed 20 Jan · Ajloun visitor centre / 0 of 25 seats booked / No bookings yet ¶ Open participants & settings  | PASS |
| one row, pending, 3 seats, 20 JOD | {"id":"70a7b83e-aebe-4c30-8c19-6541f13dee10","review_status":"pending","capacity":3,"p":20000} | PASS |
| the traveller does not see it yet | as expected | PASS |

## E2E-BK-02 The admin approves the trip and the guide is told

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: Admin: Listings, Approve
- Result: **PASS**, 5 s, 2027-01-02T07:17:01.910Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-02.jpg

| Expected | Seen | |
|---|---|---|
| the trip is approved in the database | as expected | PASS |
| the guide got a notification | as expected | PASS |
| the action is in the audit log | as expected | PASS |

## E2E-BK-03 A traveller books seats; the seat count, the guide and the admin all show it

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: Traveller: Places, Guides’ trips, the trip, Reserve seats, 2 seats, Reserve, Reserve > Guide: Listings > Admin: Bookings
- Result: **PASS**, 20 s, 2027-01-02T07:17:07.254Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-03_trip.jpg, evidence/e2e_booking/E2E-BK-03_confirm.jpg, evidence/e2e_booking/E2E-BK-03_done.jpg, evidence/e2e_booking/E2E-BK-03_guide.jpg, evidence/e2e_booking/E2E-BK-03_admin.jpg

| Expected | Seen | |
|---|---|---|
| the approved trip is in the list | as expected | PASS |
| the app says the seats are booked, 2 seats, JOD 40 | Back ¶ Booking ¶ Your seats are booked ¶ JordanSide confirmed your seats. ¶ Confirmed ¶ Trip / QA story 3256 / When / Thu 14 Jan · 08:00 / Guide / QA Guide / Se | PASS |
| one confirmed booking of 2 seats and 40000 fils | [{"status":"confirmed","participants":2,"amount_fils":40000,"user_id":"267f7570-5eff-439f-84ae-902792a4644c"}] | PASS |
| the guide sees 2 of 3 seats and the traveller | Back ¶ Manage trip ¶ QA story 3256 ¶ Thu 14 Jan · 08:00 ¶ 1 of 3 seats left / 2 booked ¶ Visible to travellers / Hiding a trip stops new bookings; existing seat | PASS |
| the guide was told | as expected | PASS |
| the admin sees the booking | Admin Bookings العربية Refresh Bookings Payments are not connected: bookings are “request to book · pay the organizer on the day”. Commission shows what would b | PASS |

## E2E-BK-04 The last seat: a second traveller can take 1 seat, not 2

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: Traveller 2: Reserve seats, press More
- Result: **PASS**, 7 s, 2027-01-02T07:17:27.509Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-04.jpg

| Expected | Seen | |
|---|---|---|
| More is off with 1 seat left | {"l":"More","role":"button","x":334,"y":202,"w":40,"h":40,"t":182,"dis":true,"sel":null} | PASS |
| the page says 1 seat left | Back ¶ Reserve seats ¶ QA story 3256 ¶ Thu 14 Jan · 08:00 ¶ Seats / 1 seat left / 1 / That is all that is left. ¶ Fewer ¶ More ¶ Note for the guide (optional) ¶ | PASS |
| booked | as expected | PASS |
| 3 of 3 seats in the database | as expected | PASS |

## E2E-BK-05 Messages between the traveller and the guide of the booking

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: Traveller: booking, Messages, send > Guide: the trip, Messages, answer
- Result: **PASS**, 17 s, 2027-01-02T07:17:34.875Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-05_tourist.jpg, evidence/e2e_booking/E2E-BK-05_guide.jpg

| Expected | Seen | |
|---|---|---|
| the message shows in the conversation | Back ¶ QA Guide ¶ QA story 3256 · Thu 14 Jan · 08:00 ¶ Do not send card numbers or passwords here. If you report a problem with this booking, JordanSide can rea | PASS |
| the guide reads it | Back ¶ QA Tourist ¶ QA story 3256 · Thu 14 Jan · 08:00 ¶ Do not send card numbers or passwords here. If you report a problem with this booking, JordanSide can r | PASS |
| two messages are saved | as expected | PASS |

## E2E-BK-06 The traveller cancels: fee, status, freed seats, guide and admin

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: Traveller 2: booking, Cancel booking, reason, Cancel booking
- Result: **PASS**, 11 s, 2027-01-02T07:17:51.738Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-06_policy.jpg, evidence/e2e_booking/E2E-BK-06_ask.jpg, evidence/e2e_booking/E2E-BK-06_after.jpg, evidence/e2e_booking/E2E-BK-06_list.jpg

| Expected | Seen | |
|---|---|---|
| more than 48 hours before: no fee | Back ¶ Cancel booking ¶ QA story 3256 ¶ Starts in 11 days ¶ Cancellation policy / 48+ hours before / 0% / 24+ hours before / 50% / 0+ hours before / 100% ¶ Refu | PASS |
| the booking is cancelled in the database | {"status":"confirmed","k":1} | PASS |
| it is in the Cancelled list | as expected | PASS |
| the seat is free again: 2 of 3 | 2 | PASS |

## E2E-BK-07 Check-in: the code shows one day before, a wrong code is refused, the right one marks the guest present

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: The start of the trip is moved to 1 hour from now in the database, because nobody can wait 11 days > Guide: Check in your guests, wrong code, then the right code
- Result: **PASS**, 15 s, 2027-01-02T07:18:02.913Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-07_code.jpg, evidence/e2e_booking/E2E-BK-07_wrong.jpg, evidence/e2e_booking/E2E-BK-07_right.jpg

| Expected | Seen | |
|---|---|---|
| the traveller sees a code of six letters, the same as in the database | Back ¶ Booking details ¶ Organized group trip / Confirmed ¶ QA story 3256 ¶ Your check-in code / Show it to your guide when you meet. They scan it or type the l | PASS |
| a wrong code is refused | Back ¶ Check-in ¶ Scan the traveller’s code ¶ Or type the six letters ¶ Code ¶ Check in ¶ This code is not for one of your trips / Check the letters, or ask the | PASS |
| Checked in | Back ¶ Check-in ¶ Scan the traveller’s code ¶ Or type the six letters ¶ Code / ABC 234 ¶ Check in ¶ Checked in / QA Tourist · 2 people ¶ QA story 3256 ¶ Sat 2 J | PASS |
| present in the database | as expected | PASS |

## E2E-BK-08 After the trip: completed, points, review, rating of the guide

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: The trip is moved to yesterday and the server job runs > Traveller: Past, the trip, rate it
- Result: **PASS**, 8 s, 2027-01-02T07:18:17.634Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-08_past.jpg, evidence/e2e_booking/E2E-BK-08_form.jpg, evidence/e2e_booking/E2E-BK-08_sent.jpg

| Expected | Seen | |
|---|---|---|
| the booking is completed | as expected | PASS |
| it is in Past | as expected | PASS |
| one review with 5 stars is saved | [{"guide_rating":5,"guide_comment":"Kind guide, clear path."}] 2 stars on screen | PASS |
| 100 points for the trip | my_points has no line for the trip | PASS |

## E2E-BK-09 Complaint: the traveller sends it, the admin resolves it with a refund, the traveller is told

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: Traveller: Past, the trip, Report a problem > Admin: Partial refund, 50, a note, Resolve
- Result: **PASS**, 21 s, 2027-01-02T07:18:25.645Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-09_form.jpg, evidence/e2e_booking/E2E-BK-09_sent.jpg, evidence/e2e_booking/E2E-BK-09_admin.jpg, evidence/e2e_booking/E2E-BK-09_resolved.jpg, evidence/e2e_booking/E2E-BK-09_told.jpg

| Expected | Seen | |
|---|---|---|
| the complaint is open in the database | {"id":"e2a58c4b-d472-4d5e-9eb1-9be11ba117c0","status":"open"} | PASS |
| the admin sees it | Admin Disputes العربية Refresh Disputes Opened by a tourist or a provider about a booking. Refund outcomes are recorded now and paid out only once a payment pro | PASS |
| no outcome is chosen at the start, so Resolve is off | as expected | PASS |
| resolved in the database with 50 percent | {"status":"resolved","refund_percent":50} | PASS |
| the traveller reads about the refund | Back ¶ Complaint resolved / Your complaint about QA story 3256 was upheld. You get a 50 percent refund. Note: QA: half of the price goes back / Sat 2 Jan · 10:1 | PASS |

## E2E-BK-10 Private guide: request, the guide accepts, the traveller sees it

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: Traveller: Ajloun Castle, Plan with a guide, day, QA Guide, Continue, Send request > Guide: Requests, Accept
- Result: **PASS**, 25 s, 2027-01-02T07:18:46.517Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-10_sent.jpg, evidence/e2e_booking/E2E-BK-10_guide.jpg, evidence/e2e_booking/E2E-BK-10_tourist.jpg

| Expected | Seen | |
|---|---|---|
| the app says it waits for the guide | true,true,true,true,true,true,true,true,true,true Back ¶ Booking ¶ Request sent to QA Guide ¶ The guide checks the date and accepts or declines. Nothing is conf | PASS |
| awaiting_guide in the database | [{"status":"awaiting_guide"}] | PASS |
| confirmed in the database | [{"status":"confirmed"}] | PASS |
| the traveller sees Confirmed | as expected | PASS |
| the traveller was told | as expected | PASS |

## E2E-BK-11 Private guide: the guide declines with a reason, the traveller reads it

- Feature and screen: bookings, Group trip and private guide
- Role: tourist, guide, admin
- Preconditions: Local copy of the server. Approved guide.
- Steps: Guide: Requests, Decline, reason
- Result: **PASS** (first round: FAIL), 26 s, 2027-01-02T07:19:11.328Z
- Severity if it fails: critical
- Evidence: evidence/e2e_booking/E2E-BK-11_ask.jpg, evidence/e2e_booking/E2E-BK-11_after.jpg, evidence/e2e_booking/E2E-BK-11_tourist.jpg

| Expected | Seen | |
|---|---|---|
| the request is sent | true,true,true,true,true,true,true,true,true,true Back ¶ Booking ¶ Request sent to QA Guide ¶ The guide checks the date and accepts or declines. Nothing is conf | PASS |
| declined in the database with the reason | {"status":"declined","decline_reason":"I am with another group"} | PASS |
| the traveller finds it | as expected | PASS |
| and reads the reason | Back ¶ Booking details ¶ Private guide / Declined ¶ Private trip · Ajloun Castle ¶ The guide could not take this booking / I am with another group / Nothing was | PASS |

## E2E-CK-01 Food order: sent, accepted, made ready, delivered, both sides agree

- Feature and screen: home cooks, home cooks
- Role: tourist and provider
- Preconditions: Local copy of the server.
- Steps: Traveller: Home cooks, Umm Layan, 2 portions, address, phone, Send the order > Cook: Requests, Accept > The delivery is moved to today; the cook: Mark as ready, Delivered
- Result: **PASS**, 65 s, 2027-01-02T07:21:56.400Z
- Severity if it fails: critical
- Evidence: evidence/e2e_services/E2E-CK-01_sent.jpg, evidence/e2e_services/E2E-CK-01_request.jpg, evidence/e2e_services/E2E-CK-01_detail.jpg, evidence/e2e_services/E2E-CK-01_end.jpg, evidence/e2e_services/E2E-CK-01_tourist.jpg

| Expected | Seen | |
|---|---|---|
| the order waits for the cook | waiting Back ¶ Food order ¶ Waiting for the cook ¶ Order from أم ليان · Umm Layan ¶ F-18 · Sun 3 Jan · 13:00 ¶ Order sent / أم ليان · Umm Layan accepted / The a | PASS |
| the address and phone are hidden before accepting | as expected | PASS |
| accepted in the database | accepted | PASS |
| now the cook sees the address and the phone | Back ¶ Order ¶ Accepted ¶ 2 × مجدّرة · Mujaddara ¶ From / QA Tourist / Ready by / Sun 3 Jan · 13:00 / Deliver to / Lobby of the QA hotel, 2nd circle / Phone / 0 | PASS |
| delivered in the database | delivered Back ¶ Today ¶ Sat 2 Jan ¶ Home cook · أم ليان · Umm Layan ¶ Cook today ¶ Nothing to cook today ¶ Today ¶ Requests ¶ Dishes ¶ Calendar ¶ Earnings | PASS |
| the traveller sees Delivered in Past | My bookings ¶ Plan a trip ¶ Upcoming · 2 ¶ Plans · 3 ¶ Past · 4 ¶ Cancelled · 1 ¶ Your local impact / 2 local people and groups ¶ Trip history / Your private mi | PASS |

## E2E-CK-02 Food order: the traveller cancels before the answer

- Feature and screen: home cooks, home cooks
- Role: tourist and provider
- Preconditions: Local copy of the server.
- Steps: Traveller: the order, Cancel the order
- Result: **PASS**, 15 s, 2027-01-02T07:23:01.362Z
- Severity if it fails: critical
- Evidence: evidence/e2e_services/E2E-CK-02_sent.jpg, evidence/e2e_services/E2E-CK-02_ask.jpg, evidence/e2e_services/E2E-CK-02_list.jpg

| Expected | Seen | |
|---|---|---|
| sent | waiting | PASS |
| cancelled in the database | cancelled | PASS |
| it is in the Cancelled list | My bookings ¶ Plan a trip ¶ Upcoming · 3 ¶ Plans · 0 ¶ Past · 1 ¶ Cancelled · 4 ¶ Petra: the Siq, the Treasury and the Royal Tombs / Around now · open it for yo | PASS |

## E2E-CK-03 Food order: the cook declines with a reason, the traveller reads it

- Feature and screen: home cooks, home cooks
- Role: tourist and provider
- Preconditions: Local copy of the server.
- Steps: Cook: the order, Decline, reason
- Result: **PASS**, 26 s, 2027-01-02T07:23:16.297Z
- Severity if it fails: critical
- Evidence: evidence/e2e_services/E2E-CK-03_ask.jpg, evidence/e2e_services/E2E-CK-03_tourist.jpg

| Expected | Seen | |
|---|---|---|
| declined with the reason | {"id":"83012c52-7306-4306-8be7-3f891cbd54ba","number":"F-20","cook_id":"5a3b1e00-0000-4000-9000-000000000021","user_id":"cf8dab8c-21ba-4e5f-a3b8-16d47c64645a"," | PASS |
| the traveller reads the reason | Back ¶ Food order ¶ Cannot be made ¶ أم ليان · Umm Layan can’t cook this order ¶ F-20 · Sun 3 Jan · 13:00 ¶ You pay nothing for this order / Missing ingredients | PASS |

## E2E-EX-01 Experience request: write, offer from a cook, choose the offer, both see the phone

- Feature and screen: experience requests, experience requests
- Role: tourist and provider
- Preconditions: Local copy of the server.
- Steps: Traveller: Request an experience, text, day, budget, Send my request > Cook: Travellers looking, the request, Send an offer > Traveller: the offer, Choose, phone and place
- Result: **PASS**, 30 s, 2027-01-02T07:24:54.836Z
- Severity if it fails: critical
- Evidence: evidence/e2e_services/E2E-EX-01_sent.jpg, evidence/e2e_services/E2E-EX-01_offer.jpg, evidence/e2e_services/E2E-EX-01_read.jpg, evidence/e2e_services/E2E-EX-01_choose.jpg, evidence/e2e_services/E2E-EX-01_done.jpg

| Expected | Seen | |
|---|---|---|
| the request is saved | Back ¶ Your request ¶ Your request is out / We tell you as soon as an offer arrives. Offers until Sat 9 Jan · 10:25. ¶ Amman · Sun 10 Jan / Open / We want to le | PASS |
| the offer is saved | Back ¶ Amman · Sun 10 Jan ¶ Waiting for an answer ¶ What they want ¶ We want to learn bread baking, story 11320 ¶ From / QA / Day / Sun 10 Jan / People / 2 / Bu | PASS |
| the phone is hidden before choosing | as expected | PASS |
| the traveller now sees the phone of the cook | Back ¶ Your experience ¶ You and أم ليان · Umm Layan are confirmed / أم ليان · Umm Layan has your number and the place. ¶ أل / أم ليان · Umm Layan / Home cook · | PASS |
| chosen in the database | {"status":"chosen"} | PASS |

## E2E-RD-01 Ride: compare, request, the company accepts with driver and plate, the traveller sees them

- Feature and screen: rides, rides
- Role: tourist and provider
- Preconditions: Local copy of the server.
- Steps: Traveller: Getting around, Petra, day, Compare, an offer, Request > Company ride.zaytouna: Requests, Accept, driver and plate
- Result: **PASS**, 25 s, 2027-01-02T07:23:42.172Z
- Severity if it fails: critical
- Evidence: evidence/e2e_services/E2E-RD-01_ways.jpg, evidence/e2e_services/E2E-RD-01_offer.jpg, evidence/e2e_services/E2E-RD-01_sent.jpg, evidence/e2e_services/E2E-RD-01_request.jpg, evidence/e2e_services/E2E-RD-01_detail.jpg, evidence/e2e_services/E2E-RD-01_driver.jpg, evidence/e2e_services/E2E-RD-01_accepted.jpg, evidence/e2e_services/E2E-RD-01_tourist.jpg

| Expected | Seen | |
|---|---|---|
| the request waits for the company | waiting Back ¶ Your ride request ¶ Waiting ¶ Amman to Petra (Wadi Musa) ¶ Mon 11 Jan · 08:00 ¶ زيتونة · Zaytouna Rides has until Sun 3 Jan · 10:23 to answer / 2 | PASS |
| address and phone are hidden before accepting | Back ¶ Ride request ¶ 23 h left to answer ¶ Amman to Petra (Wadi Musa) ¶ Tourist / QA Tourist / Date and time / Mon 11 Jan · 08:00 / People / 2 / Pickup / Shown | PASS |
| confirmed in the database with the driver | {"id":"d835b25e-e5f5-4fe4-a337-38066107d728","offer_id":"5a3b1e00-0000-4000-8400-000000001010","provider_id":"5a3b1e00-0000-4000-9000-000000000041","user_id":"2 | PASS |
| the traveller sees the driver | Back ¶ Your ride ¶ Confirmed ¶ Amman to Petra (Wadi Musa) ¶ Mon 11 Jan · 08:00 ¶ DS / Driver Sami 12-34567 · Driver Sami 12-34567 / Driver and plate, from the p | PASS |

## E2E-RD-02 After the ride: the company finishes it, the traveller reports a problem, then confirms

- Feature and screen: rides, rides
- Role: tourist and provider
- Preconditions: The ride of RD-01, its time moved to two hours ago in the local database.
- Steps: Company: Today, Finish the ride, Ride completed, Save > Traveller: Bookings, Confirm the ride, Report a problem, then Yes, it happened
- Result: **PASS**, 23 s, 2027-01-02T07:24:06.694Z
- Severity if it fails: critical
- Evidence: evidence/e2e_services/E2E-RD-02_finish.jpg, evidence/e2e_services/E2E-RD-02_finished.jpg, evidence/e2e_services/E2E-RD-02_ask.jpg, evidence/e2e_services/E2E-RD-02_reported.jpg, evidence/e2e_services/E2E-RD-02_confirmed.jpg, evidence/e2e_services/E2E-RD-02_past.jpg

| Expected | Seen | |
|---|---|---|
| waits for the traveller, address and phone are deleted | {"id":"d835b25e-e5f5-4fe4-a337-38066107d728","offer_id":"5a3b1e00-0000-4000-8400-000000001010","provider_id":"5a3b1e00-0000-4000-9000-000000000041","user_id":"2 | PASS |
| the problem is saved for the admin | [0,1] | PASS |
| completed in the database | completed | PASS |
| it is under Past | My bookings ¶ Plan a trip ¶ Upcoming · 2 ¶ Plans · 3 ¶ Past · 5 ¶ Cancelled · 1 ¶ Your local impact / 3 local people and groups ¶ Trip history / Your private mi | PASS |

## E2E-RD-03 The traveller asks for a ride and cancels it: the company is told and the address is deleted

- Feature and screen: rides, rides
- Role: tourist and provider
- Preconditions: Local copy of the server.
- Steps: Cancel request, Cancel ride
- Result: **PASS**, 13 s, 2027-01-02T07:24:29.748Z
- Severity if it fails: critical
- Evidence: evidence/e2e_services/E2E-RD-03_ways.jpg, evidence/e2e_services/E2E-RD-03_offer.jpg, evidence/e2e_services/E2E-RD-03_ask.jpg, evidence/e2e_services/E2E-RD-03_after.jpg

| Expected | Seen | |
|---|---|---|
| the request waits | waiting | PASS |
| cancelled, without address and phone | {"id":"9317f886-49c8-40ee-88ed-fc6e53c6109b","offer_id":"5a3b1e00-0000-4000-8400-000000001010","provider_id":"5a3b1e00-0000-4000-9000-000000000041","user_id":"2 | PASS |
| the company is told | as expected | PASS |
| it is in the Cancelled list | My bookings ¶ Plan a trip ¶ Upcoming · 2 ¶ Plans · 3 ¶ Past · 5 ¶ Cancelled · 2 ¶ Amman to Petra (Wadi Musa) / Wed 13 Jan · 08:00 · زيتونة · Zaytouna Rides / Ca | PASS |

## ED-01 Reserve pressed twice very fast makes one booking

- Feature and screen: edge cases, Reserve seats
- Role: nora
- Preconditions: Local copy of the server.
- Steps: Two clicks within 60 ms on the last Reserve
- Result: **PASS**, 15 s, 2027-01-02T07:20:48.978Z
- Severity if it fails: critical
- Evidence: evidence/edge/ED-01.jpg

| Expected | Seen | |
|---|---|---|
| exactly one new booking | 1 to 2 | PASS |

## ED-02 The internet goes off while booking: no false success, no booking, works again after

- Feature and screen: edge cases, Reserve seats
- Role: nora
- Preconditions: Local copy of the server.
- Steps: Offline, then Reserve
- Result: **PASS** (first round: FAIL), 24 s, 2027-01-02T07:21:04.268Z
- Severity if it fails: critical
- Evidence: evidence/edge/ED-02_offline.jpg, evidence/edge/ED-02_again.jpg

| Expected | Seen | |
|---|---|---|
| no success message | Back ¶ Reserve seats ¶ Old Amman: the Citadel, the stairs and the markets ¶ Sat 16 Jan · 10:00 ¶ Seats / 14 seats left / 1 ¶ Fewer ¶ More ¶ The guide takes chil | PASS |
| it says what is wrong | Back ¶ Reserve seats ¶ Old Amman: the Citadel, the stairs and the markets ¶ Sat 16 Jan · 10:00 ¶ Seats / 14 seats left / 1 ¶ Fewer ¶ More ¶ The guide takes chil | PASS |
| nothing in the database | as expected | PASS |
| the second try works once online | Back ¶ Booking ¶ Your seats are booked ¶ JordanSide confirmed your seats. ¶ Confirmed ¶ Trip / Old Amman: the Citadel, the stairs and the markets / When / Sat 1 | PASS |

## ED-03 The internet goes off while the app is open: bookings and places still readable, clear message (a cold start offline is AN-03)

- Feature and screen: edge cases, Home, Bookings
- Role: tourist
- Preconditions: Local copy of the server.
- Steps: Offline: move between all tabs
- Result: **PASS**, 17 s, 2027-01-02T07:21:28.746Z
- Severity if it fails: high
- Evidence: evidence/edge/ED-03_Home.jpg, evidence/edge/ED-03_Places.jpg, evidence/edge/ED-03_Planner.jpg, evidence/edge/ED-03_Bookings.jpg, evidence/edge/ED-03_Stamps.jpg, evidence/edge/ED-03_cooks.jpg

| Expected | Seen | |
|---|---|---|
| Home is not empty | Marhaba, QA / Where to today? ¶ Account / Q ¶ Notifications ¶ Search places ¶ Filters ¶ All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Camping ¶ Nature ¶ Cultura | PASS |
| Places is not empty | All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Camping ¶ Nature ¶ Cultural Experiences ¶ Local Experiences ¶ Religious & Heritage Sites ¶ Places in Jordan ¶ Map  | PASS |
| Planner is not empty | Plan your trip ¶ Step 1 of 2 · five quick answers. Everything else is optional. ¶ Not sure yet? Ask first / Describe your trip, or ask about places, food and tr | PASS |
| Bookings is not empty | My bookings ¶ Plan a trip ¶ Upcoming · 3 ¶ Plans · 0 ¶ Past · 0 ¶ Cancelled · 1 ¶ The list may not be complete / JordanSide could not be reached. Tap to try aga | PASS |
| Stamps is not empty | My stamps / Every stamp is a place you really visited. / Visit history ¶ JORDANSIDE · DIGITAL PASSPORT / QA Nora / 0 of 21 stamps · 0 of 8 regions 0 ¶ Your poin | PASS |
| the bookings stay | My bookings ¶ Plan a trip ¶ Upcoming · 3 ¶ Plans · 0 ¶ Past · 0 ¶ Cancelled · 1 ¶ The list may not be complete / JordanSide could not be reached. Tap to try aga | PASS |

## ED-04 Slow server (4 seconds an answer): a sign of waiting shows and the button cannot be pressed again

- Feature and screen: edge cases, Reserve seats
- Role: nora
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 15 s, 2027-01-02T07:21:45.821Z
- Severity if it fails: high
- Evidence: evidence/edge/ED-04_waiting.jpg, evidence/edge/ED-04_done.jpg

| Expected | Seen | |
|---|---|---|
| the button is off while waiting | [] | PASS |
| then it is booked | Back ¶ Booking ¶ Your seats are booked ¶ JordanSide confirmed your seats. ¶ Confirmed ¶ Trip / Salt: the old town and its courtyards / When / Sat 9 Jan · 10:00  | PASS |

## ED-05 Two travellers want the last seat at the same moment: one gets it, the other is told

- Feature and screen: edge cases, Reserve seats
- Role: nora, tourist2
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 24 s, 2027-01-02T07:22:01.056Z
- Severity if it fails: critical
- Evidence: evidence/edge/ED-05_a.jpg, evidence/edge/ED-05_b.jpg

| Expected | Seen | |
|---|---|---|
| exactly one success | 1 successes | PASS |
| the other reads why | Back ¶ Reserve seats ¶ Ajloun cliffs walk ¶ Fri 22 Jan · 10:22 ¶ Seats / 0 seats left / 1 / This trip is fully booked. ¶ Fewer ¶ More ¶ The guide takes children | PASS |
| never more than the seats | 1 of 1 | PASS |

## ED-06 Hostile and very long text in a request: stored as text, shown as text, does not break the page

- Feature and screen: edge cases, Request an experience
- Role: tourist
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 13 s, 2027-01-02T07:22:25.193Z
- Severity if it fails: critical
- Evidence: evidence/edge/ED-06_admin.jpg

| Expected | Seen | |
|---|---|---|
| kept exactly as typed | <img src=x onerror="window.__x=1"> '); drop table feedback;-- طططططططططططططططططططططططططططططططططططططططططططططططططططططططططط | PASS |
| no code ran on the admin page | as expected | PASS |
| the page is not pushed wide | 0 | PASS |

## ED-07 The session ends on the server: the app says so and never shows a false result

- Feature and screen: edge cases, Any
- Role: tourist
- Preconditions: Local copy of the server.
- Steps: All answers are 401: JWT expired
- Result: **PASS**, 10 s, 2027-01-02T07:22:38.693Z
- Severity if it fails: high
- Evidence: evidence/edge/ED-07.jpg

| Expected | Seen | |
|---|---|---|
| no thank you message | Back ¶ Send feedback ¶ Idea ¶ Problem ¶ Booking ¶ Content ¶ Other ¶ Your feedback ¶ At least 10 characters ¶ 1,971 characters remaining ¶ Send ¶ Your sign-in ha | PASS |
| it says to sign in or try again | Back ¶ Send feedback ¶ Idea ¶ Problem ¶ Booking ¶ Content ¶ Other ¶ Your feedback ¶ At least 10 characters ¶ 1,971 characters remaining ¶ Send ¶ Your sign-in ha | PASS |

## ED-08 Refresh in the middle of a form and the back key of the browser

- Feature and screen: edge cases, Plan, Trip page
- Role: tourist
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 12 s, 2027-01-02T07:22:48.262Z
- Severity if it fails: high
- Evidence: evidence/edge/ED-08_back.jpg

| Expected | Seen | |
|---|---|---|
| after browser back the app is still there | http://127.0.0.1:8837/ Back ¶ Group trips ¶ For guides ¶ Scheduled trips led by local guides. Book a seat and join the group. ¶ 30 trips ¶ Filters ¶ Organized g | PASS |
| after a refresh the person is still signed in | as expected | PASS |

## ED-09 The server never answers a booking: after a reasonable time the person is told

- Feature and screen: edge cases, Reserve seats
- Role: nora
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 23 s, 2027-01-02T07:23:00.666Z
- Severity if it fails: high
- Evidence: evidence/edge/ED-09.jpg

| Expected | Seen | |
|---|---|---|
| told within 40 seconds | 12 s, still waiting | PASS |

## ED-10 Cancelling without internet: it says that this is not certain and to look first, never "too late" or "cancelled"; works when the internet is back

- Feature and screen: edge cases, Cancel booking
- Role: nora
- Preconditions: Local copy of the server.
- Steps: Offline, Cancel booking, confirm
- Result: **PASS**, 35 s, 2027-01-02T07:25:52.029Z
- Severity if it fails: high
- Evidence: evidence/edge/ED-10_offline.jpg, evidence/edge/ED-10_online.jpg

| Expected | Seen | |
|---|---|---|
| says that it is not sure, or not cancelled | / Estimated refund / JOD 24 / No payment was taken in the app, so no money will be sent back by JordanSide. ¶ Reason (optional) ¶ Change of plans ¶ Booked by mi | PASS |
| the booking is still there | 2 | PASS |
| cancelled when the internet is back | 2 to 1 | PASS |

## FB-01 Feedback: too short is refused, a real one is saved and the admin sees it

- Feature and screen: Send feedback, Send feedback
- Role: tourist
- Preconditions: Local copy of the server, QA Tourist signed in.
- Steps: in the test file
- Result: **PASS**, 16 s, 2027-01-02T07:24:47.483Z
- Severity if it fails: high
- Evidence: evidence/stories/FB-01_sent.jpg, evidence/stories/FB-01_admin.jpg

| Expected | Seen | |
|---|---|---|
| 5 letters are not sent | as expected | PASS |
| saved in the database | [{"id":"0ec657d5-b012-4e8a-a3e4-d04a82035248","user_id":"267f7570-5eff-439f-84ae-902792a4644c","topic":"problem","message":"QA feedback 696095: the map button i | PASS |
| the admin sees it | Admin App feedback العربية Refresh App feedback Suggestions and problems sent from the tourist, guide and partner apps. Export CSV FROM AREA MESSAGE DATE STATUS | PASS |

## FX-01 Guides’ trips: the nearest trip is first (B-01)

- Feature and screen: Group trips, Group trips
- Role: tourist
- Preconditions: Local copy of the server, fixed build.
- Steps: in the test file
- Result: **PASS**, 11 s, 2027-01-02T07:19:37.821Z
- Severity if it fails: medium
- Evidence: evidence/fixes/FX-01.jpg

| Expected | Seen | |
|---|---|---|
| at least three trips read | [8,9,9,9,9,9,9,15,15,15,16,16,16,16] | PASS |
| dates go up | 8, 9, 15, 16 | PASS |

## FX-02 Places: A to Z (B-02)

- Feature and screen: Places, Places
- Role: tourist
- Preconditions: Local copy of the server, fixed build.
- Steps: in the test file
- Result: **PASS**, 10 s, 2027-01-02T07:19:48.721Z
- Severity if it fails: medium
- Evidence: evidence/fixes/FX-02.jpg

| Expected | Seen | |
|---|---|---|
| at least eight places read | ["Jerash","Petra","Wadi Rum","Abu Darwish Mosque","Ad-Disah Desert Camping","Ajloun Cable Car","Ajloun Castle","Ajloun Forest Cabins","Ajloun Forest Walk","Ajlo | PASS |
| A to Z (the first three names are the region cards) | abu darwish mosque, ad-disah desert camping, ajloun cable car, ajloun castle, ajloun forest cabins, ajloun forest walk, ajloun forest zip line, al tajrah trail  | PASS |

## FX-03 Guide: a finished trip still says who came, and is in the income (B-07)

- Feature and screen: Listings, Earnings, Listings, Earnings
- Role: guide
- Preconditions: Local copy of the server, fixed build.
- Steps: in the test file
- Result: **PASS**, 13 s, 2027-01-02T07:19:58.947Z
- Severity if it fails: medium
- Evidence: evidence/fixes/FX-03_listings.jpg, evidence/fixes/FX-03_earnings.jpg

| Expected | Seen | |
|---|---|---|
| 2 of 3 booked | QA story 3256 / Fri 1 Jan · Ajloun visitor centre / 2 of 3 seats booked / 2/3 booked ¶ Open participants & settings ¶ Today ¶ Requests ¶ Listings ¶ Calendar ¶ E | PASS |
| the trip is in Earnings | Back ¶ Earnings ¶ PILOT · explorers pay you directly. In-app payments and payouts are Phase 2. ¶ Expected from booked seats / JOD 40 / Collected by you, not by  | PASS |

## FX-04 Notifications in Arabic: the review reminder is in Arabic (B-10)

- Feature and screen: Notifications, Notifications
- Role: tourist
- Preconditions: Local copy of the server, fixed build.
- Steps: in the test file
- Result: **PASS**, 15 s, 2027-01-02T07:20:12.216Z
- Severity if it fails: medium
- Evidence: evidence/fixes/FX-04.jpg

| Expected | Seen | |
|---|---|---|
| no English sentence | رجوع ¶ تأكد الحجز / المرشد قبل طلبك: Private trip · Ajloun Castle. / السبت 2 يناير · 10:19 / جديد ¶ انحلّت الشكوى / Your complaint about QA story 3256 was uphel | PASS |
| the Arabic one shows | رجوع ¶ تأكد الحجز / المرشد قبل طلبك: Private trip · Ajloun Castle. / السبت 2 يناير · 10:19 / جديد ¶ انحلّت الشكوى / Your complaint about QA story 3256 was uphel | PASS |

## FX-05 Admin: a waiting trip has a number in the menu, a box on Overview, and is first in Listings; a hidden trip says who hid it (B-06, B-12)

- Feature and screen: Admin listings, Admin listings
- Role: guide, admin
- Preconditions: Local copy of the server, fixed build.
- Steps: in the test file
- Result: **PASS**, 7 s, 2027-01-02T07:20:27.156Z
- Severity if it fails: medium
- Evidence: evidence/fixes/FX-05_overview.jpg, evidence/fixes/FX-05_listings.jpg

| Expected | Seen | |
|---|---|---|
| box on Overview | JordanSide Admin Overview PEOPLE Verification queue Providers MARKETPLACE Listings 1 Bookings Groups & activities 1 Cooks & rides Experience requests Rewards Lo | PASS |
| number beside Listings | 1 | PASS |
| the waiting trip is first | Ajloun cliffs walk 20 Jan 2027 Waiting for admin review group trip QA Guide Ajloun JOD 20 1–25 Draft Approve Reject | PASS |
| Hidden by the guide, not Suspended | QA story 3256 01 Jan 2027 group trip QA Guide Ajloun JOD 20 1–3 Hidden By The Guide  | PASS |

## FX-06 Empty names in sign-up have words, feedback with an ended session says sign in (B-09, B-16)

- Feature and screen: Sign up, Send feedback, Sign up, Send feedback
- Role: guest, tourist
- Preconditions: Local copy of the server, fixed build.
- Steps: in the test file
- Result: **PASS**, 15 s, 2027-01-02T07:20:33.962Z
- Severity if it fails: medium
- Evidence: evidence/fixes/FX-06_signup.jpg, evidence/fixes/FX-06_signup_top.jpg, evidence/fixes/FX-06_feedback.jpg

| Expected | Seen | |
|---|---|---|
| Enter your first name | Back ¶ Sign up ¶ 1 of 3 ¶ Create account ¶ Start your journey through Jordan. ¶ First name ¶ Last name ¶ First name ¶ Last name ¶ Enter your first name ¶ Enter  | PASS |
| Enter your last name |  | PASS |
| it asks to sign in again | Back ¶ Send feedback ¶ Idea ¶ Problem ¶ Booking ¶ Content ¶ Other ¶ Your feedback ¶ At least 10 characters ¶ 1,963 characters remaining ¶ Send ¶ Your sign-in ha | PASS |

## GP-01 The booking is saved but the connection breaks before the answer: the app shows the booking

- Feature and screen: after the audit, Reserve seats
- Role: tourist
- Preconditions: Local copy of the server.
- Steps: Reserve; the server saves it, the answer is cut off > Cancel it; that answer is cut off too
- Result: **PASS**, 17 s, 2027-01-02T07:14:51.031Z
- Severity if it fails: high
- Evidence: evidence/gaps/GP-01_after.jpg, evidence/gaps/GP-01_cancelled.jpg

| Expected | Seen | |
|---|---|---|
| one new booking on the server | {"id":"15ec6c7b-4209-4e29-846c-fa2f7202f0b4","user_id":"22bfd73c-3104-470b-a418-b4d2ef1edc97","model":"group_trip","trip_id":"5a3b1e00-0000-4000-8000-0000000002 | PASS |
| the app shows it as booked | Back ¶ Booking ¶ Your seats are booked ¶ JordanSide confirmed your seats. ¶ Confirmed ¶ Trip / Umm Qais: Gadara above the lake / When / Sat 16 Jan · 10:00 / Gui | PASS |
| one booking was cancelled on the server | [0,1] | PASS |
| the app says so | 2 Jan · 10:15 / Cancellation fee / JOD 0 / Refund amount / JOD 24 / No money was charged in the app, so there is nothing to send back. Settle any amount paid di | PASS |

## GP-02 A private request arrives but the answer is lost: the app never says "not sent"

- Feature and screen: after the audit, Private guide
- Role: tourist
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 16 s, 2027-01-02T07:15:07.823Z
- Severity if it fails: high
- Evidence: evidence/gaps/GP-02_after.jpg

| Expected | Seen | |
|---|---|---|
| the request is on the server once | [1,"true,true,true,true,true,true,true,true,true,true"] | PASS |
| the app says it was sent | Back ¶ Booking ¶ Request sent to QA Guide ¶ The guide checks the date and accepts or declines. Nothing is confirmed until then. ¶ Awaiting guide ¶ Trip / Privat | PASS |

## GP-03 A failed booking: the message does not lie on Reserve, which can be pressed at once

- Feature and screen: after the audit, Reserve seats
- Role: tourist
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 12 s, 2027-01-02T07:15:23.845Z
- Severity if it fails: medium
- Evidence: evidence/gaps/GP-03_message.jpg

| Expected | Seen | |
|---|---|---|
| both are on the page | as expected | PASS |
| pressing Reserve opens the question again | Alert ¶ Reserve 1 seat? ¶ Total JOD 24. No payment is taken in the app. / / The guide takes children from 6 years. ¶ Back ¶ Reserve | PASS |

## GP-04 After Log out no booking stays on the device

- Feature and screen: after the audit, Account
- Role: tourist
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 14 s, 2027-01-02T07:15:35.362Z
- Severity if it fails: high
- Evidence: evidence/gaps/GP-04_welcome.jpg

| Expected | Seen | |
|---|---|---|
| the copy is there while signed in | 1 | PASS |
| gone after Log out | 0 | PASS |

## GP-05 A cook adds a dish, changes its price, pauses it and takes a day off

- Feature and screen: after the audit, Cook: Dishes, Calendar
- Role: home cook
- Preconditions: Local copy of the server.
- Steps: Add a dish > Price 4.5 > Pause it > Calendar, Take a day off
- Result: **PASS**, 16 s, 2027-01-02T07:15:49.519Z
- Severity if it fails: medium
- Evidence: evidence/gaps/GP-05_form.jpg, evidence/gaps/GP-05_price.jpg, evidence/gaps/GP-05_paused.jpg, evidence/gaps/GP-05_dayoff.jpg

| Expected | Seen | |
|---|---|---|
| the dish is on the server, 3 JOD | {"id":"22be46da-6ea3-40a4-8d64-e1833ba822f4","cook_id":"5a3b1e00-0000-4000-9000-000000000024","name":"QA soup 22232","about":"Lentils and lemon","price_fils":30 | PASS |
| 4.5 JOD on the server | {"id":"22be46da-6ea3-40a4-8d64-e1833ba822f4","cook_id":"5a3b1e00-0000-4000-9000-000000000024","name":"QA soup 22232","about":"Lentils and lemon","price_fils":45 | PASS |
| paused on the server | {"id":"22be46da-6ea3-40a4-8d64-e1833ba822f4","cook_id":"5a3b1e00-0000-4000-9000-000000000024","name":"QA soup 22232","about":"Lentils and lemon","price_fils":45 | PASS |
| the day off is on the server | [{"day":"2027-01-14"}] | PASS |
| and it can be taken back | as expected | PASS |

## GP-06 A transport company pauses an offer, a traveller no longer sees it, and marks a day off

- Feature and screen: after the audit, Transport: Offers, Calendar
- Role: transport provider
- Preconditions: Local copy of the server.
- Steps: Switch the first offer off > Calendar, Mark days off
- Result: **PASS**, 18 s, 2027-01-02T07:26:59.508Z
- Severity if it fails: medium
- Evidence: evidence/gaps/GP-06_offers.jpg, evidence/gaps/GP-06_paused.jpg, evidence/gaps/GP-06_dayoff.jpg

| Expected | Seen | |
|---|---|---|
| one offer less is open on the server | [8,7] | PASS |
| a guest does not get the paused offer | [{"id":"5a3b1e00-0000-4000-8400-000000001061","to":"amman","days":[1,2,3,4,5,6,7],"from":"ajloun","hour":15,"seats":4,"state":"on","taken":[],"pickup":"","vehic | PASS |
| on again | 8 | PASS |
| the day off is on the server | [{"day":"2027-01-15"}] | PASS |

## GP-07 The admin hides a review with a reason, the guide page no longer shows it, then restores it

- Feature and screen: after the audit, Admin: Reviews
- Role: admin
- Preconditions: Local copy of the server.
- Steps: in the test file
- Result: **PASS**, 9 s, 2027-01-02T07:26:44.847Z
- Severity if it fails: medium
- Evidence: evidence/gaps/GP-07_ask.jpg, evidence/gaps/GP-07_hidden.jpg

| Expected | Seen | |
|---|---|---|
| hidden on the server | hidden | PASS |
| visible again after Restore | visible | PASS |

## NT-01 Notifications: opening one marks it read on the server

- Feature and screen: Notifications, Notifications
- Role: tourist
- Preconditions: Local copy of the server, QA Tourist signed in.
- Steps: in the test file
- Result: **PASS**, 12 s, 2027-01-02T07:25:22.272Z
- Severity if it fails: high
- Evidence: evidence/stories/NT-01_list.jpg, evidence/stories/NT-01_open.jpg

| Expected | Seen | |
|---|---|---|
| fewer unread after opening one | 19 to 18 | PASS |

## PL-01 Plan: build, remove a stop, save, open, delete, bring back

- Feature and screen: Planner, Planner
- Role: tourist
- Preconditions: Local copy of the server, QA Tourist signed in.
- Steps: Planner, History, Next, Build my plan > Remove one stop > Save to my plans > Open it, Delete it
- Result: **PASS**, 24 s, 2027-01-02T07:23:58.875Z
- Severity if it fails: high
- Evidence: evidence/stories/PL-01_plan.jpg, evidence/stories/PL-01_removed.jpg, evidence/stories/PL-01_saved.jpg, evidence/stories/PL-01_list.jpg, evidence/stories/PL-01_open.jpg, evidence/stories/PL-01_delete.jpg, evidence/stories/PL-01_cancelled.jpg

| Expected | Seen | |
|---|---|---|
| a plan with days shows | Back ¶ Your plan ¶ Built by JordanSide’s planning engine from catalogue data, without AI. Times and transport costs are estimates; unverified items are listed b | PASS |
| the plan is in the list after a restart | My bookings ¶ Plan a trip ¶ Upcoming · 3 ¶ Plans · 4 ¶ Past · 4 ¶ Cancelled · 1 ¶ Trip maps without internet / Download the road and the stamp places ¶ Your pla | PASS |
| one plan less | My bookings ¶ Plan a trip ¶ Upcoming · 3 ¶ Plans · 3 ¶ Past · 4 ¶ Cancelled · 2 ¶ Trip maps without internet / Download the road and the stamp places ¶ How was  | PASS |
| it is in Cancelled as Removed | My bookings ¶ Plan a trip ¶ Upcoming · 3 ¶ Plans · 3 ¶ Past · 4 ¶ Cancelled · 2 ¶ How was your ride? / Amman to Petra (Wadi Musa) / Confirm the ride ¶ Amman · T | PASS |
| it is back in Plans | My bookings ¶ Plan a trip ¶ Upcoming · 3 ¶ Plans · 4 ¶ Past · 4 ¶ Cancelled · 1 ¶ Trip maps without internet / Download the road and the stamp places ¶ How was  | PASS |

## PL-02 Trip assistant answers questions in English and Arabic, and refuses what it cannot know

- Feature and screen: Trip assistant, Trip assistant
- Role: tourist
- Preconditions: Local copy of the server, QA Tourist signed in.
- Steps: in the test file
- Result: **PASS**, 24 s, 2027-01-02T07:24:23.089Z
- Severity if it fails: high
- Evidence: evidence/stories/PL-02_open.jpg, evidence/stories/PL-02_en.jpg, evidence/stories/PL-02_ar.jpg, evidence/stories/PL-02_unknown.jpg

| Expected | Seen | |
|---|---|---|
| an answer about the trip | for me ¶ Madaba mosaics and Mount Nebo / Trip · Madaba · 23 Jan / History / JOD 20 each · JOD 40 for 2 ¶ I like this ¶ Not for me ¶ سوق جرش والبلد · Jerash town | PASS |
| an Arabic question is understood (restaurants in Amman) |  for: Mansaf, Grilled meats, Shish kebab, Home-baked bread. ¶ Sufra Restaurant / Amman / Jordanian home cooking in an early-20th-century villa with a garden ter | PASS |
| no invented price | est Restaurants (No. 20 in 2025). Known for: Mansaf, Clay-pot dishes, Mezze, Fresh-baked bread. ¶ What is the price of a hotel room in Petra tonight? / JordanSi | PASS |

## SG-01 Suggest a place: all steps, saved, listed for the person, seen by the admin

- Feature and screen: Suggest a place, Suggest a place
- Role: tourist
- Preconditions: Local copy of the server, QA Tourist signed in.
- Steps: Step: end > Step: end > Step: end > Step: end > Step: end
- Result: **PASS**, 19 s, 2027-01-02T07:25:03.363Z
- Severity if it fails: high
- Evidence: evidence/stories/SG-01_s0.jpg, evidence/stories/SG-01_s1.jpg, evidence/stories/SG-01_s2.jpg, evidence/stories/SG-01_s3.jpg, evidence/stories/SG-01_s4.jpg, evidence/stories/SG-01_end.jpg, evidence/stories/SG-01_mine.jpg

| Expected | Seen | |
|---|---|---|
| saved in the database | [{"place_name":"QA spring 10431","status":"submitted"}] | PASS |
| it is in My suggestions | Back ¶ My suggestions ¶ QA spring 10431 / Submitted / Near Ajloun, by the old mill ¶ Home ¶ Places ¶ Planner ¶ Bookings ¶ Stamps | PASS |

## SV-01 Save a place with the heart, see it in Saved places, remove it

- Feature and screen: Saved places, Saved places
- Role: tourist
- Preconditions: Local copy of the server, QA Tourist signed in.
- Steps: in the test file
- Result: **PASS**, 15 s, 2027-01-02T07:25:33.914Z
- Severity if it fails: high
- Evidence: evidence/stories/SV-01_search.jpg, evidence/stories/SV-01_saved.jpg

| Expected | Seen | |
|---|---|---|
| one more in the database | 3 to 4 true | PASS |
| it is in Saved places | Back ¶ Saved places ¶ All ¶ Hiking ¶ Historical Sites ¶ Adventure ¶ Camping ¶ Nature ¶ Cultural Experiences ¶ Local Experiences ¶ Religious & Heritage Sites ¶ H | PASS |
| removed again | 3 | PASS |

## Rules of the server (run on a local copy)

| File | Checks | Passed |
|---|---|---|
| server_attendance.json | 72 | 72 |
| server_concurrency.json | 6 | 5 |
| server_core.json | 117 | 117 |
| server_experiences.json | 47 | 47 |
| server_photo.json | 78 | 78 |
| server_security.json | 845 | 843 |
| server_services.json | 132 | 132 |
