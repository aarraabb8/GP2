# Activities, home cooks, rides and points

Added on 27 Dec 2026. This page says what each service does, who does what, and what the server needs.

## State on the server

The four migrations below are **not applied to the live project yet**. They need the team's agreement (Khaled and Ayham). Until then the app shows labelled samples with "Not active yet" and sends nothing. Once they are applied, the same app build starts to work for real. No app change is needed.

| Migration | Adds |
|---|---|
| `20261227013001_activities_and_groups` | Groups, activities, participants, problem reports |
| `20261227013002_home_cooks` | Kitchens, dishes, food orders |
| `20261227013003_rides` | Ride offers, days off, ride requests |
| `20261227013004_points_and_rewards` | Points (worked out from finished services), rewards, vouchers |

Apply them in this order. They only add tables, functions and policies. The way to undo each one is written at its top. All writes go through functions; the tables cannot be written to directly by the app.

## Who does what

**Local groups (hiking, walking and bike masar, camping, evenings)**
1. A signed-in user registers the group: Account > My group and its activities. An existing group adds the link of its page.
2. An admin checks the page and the phone number, then approves or rejects with a reason (admin site > Groups & activities).
3. The organiser adds activities. Each one is approved by an admin before people see it.
4. People join from Home > Activities, or cancel before the start. The phone of the group is shown only to people who joined.
5. The organiser sees who joined, marks who came, or cancels with a reason. Everyone who joined is notified.

**Home cooks**: an approved food provider opens a kitchen page, adds dishes, and accepts or declines orders. The customer's address and phone are shown after accepting and removed after delivery. The cook's own address is never asked for.

**Rides**: an approved transport provider adds an offer, an admin approves it, travellers request a day, and the provider answers with a driver and a plate number. The traveller confirms the ride happened.

**Points**: come only from finished services that the other side confirmed. 100 group trip, 150 private guide, 50 ride, 50 activity. Levels are Bronze 0, Silver 300, Gold 800. Spending never lowers the level.

**Rewards**: an admin adds one only after a real partner agreed. There are none by default. The voucher shows its code as text and as a QR code; an admin checks a code and marks it as used on the Rewards page.

**Attendance of trips** (migration `20261228010001`, not applied to the live project yet): the traveller shows a code on the booking, the guide scans it or types it under provider mode > Check in your guests. The guide can mark "did not come" after the start. Trip points come only from a booking that is checked in, after the trip ended.

**Local impact** (migration `20261228010002`, not applied yet): Trips > Past > Your local impact, and the Local impact page of the admin site. Amounts are booking prices, not confirmed payments. Test accounts are counted apart.

**Request an experience** (migration `20261228020001`, not applied yet): a traveller writes what they want, the day and a budget (Home > Request an experience). Approved guides, home cooks and groups see it under Requests or on the page of the group, and send one offer with a price for everyone. The traveller chooses one, and only then the two see each other's phone number. Numbers and the place are deleted when it is done or cancelled. An admin can remove a request with a reason (admin site > Experience requests) and never sees the numbers. Food from a cook is delivered.

**Safety**: confirmed trips and rides and joined activities have a safety button: 911, Tourist Police 117777, and a message about the trip that the traveller sends by WhatsApp or SMS. Nothing of it goes to the server.

**Money**: nothing is paid inside the app. People pay the cook, the driver or the group directly.

## Known limits

- An unanswered food order or ride request ends after its time limit. The traveller sees that, but gets no notification.
- Food by a cook on a guide's trip, and points for documenting an experience, exist in the demo only.
- An admin approves the cook, not every dish.
