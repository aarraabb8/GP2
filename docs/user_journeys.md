# JordanSide — User journeys A–J (Phase 1 proposal)

These are based on the proposed IA in `information_architecture.md`. Each journey gives the shortest path. "Confusion today" refers to the current build.

---

## A. First-time visitor to Jordan

| Step | Screen | User action | Information shown | Result |
|---|---|---|---|---|
| 1 | Welcome (3 slides max) | Choose language; "Explore without account" or Sign up | "Discover Jordan through the people who know it best" | Enters the app; an account is only needed to book or save |
| 2 | Quick setup (skippable, 2 questions) | Travel dates (or "not sure yet"), interests | — | Personalizes Home and Plan |
| 3 | Home | Scrolls local trips | Real trips with date, price, seats, organizer, badge | Understands the core offer |
| 4 | Home → "Plan your own trip" card, or the Plan tab | Starts the questionnaire | "AI also shows local trips that fit" | Discovers AI as an alternative |
| 5 | Plan → Questionnaire (essential: dates, party, interests, budget band; optional sections) | Answers or skips | Progress, "you can skip" | A plan is generated |
| 6 | Plan → Generated plan | Reviews days; sees the "2 local trips fit your dates" card | Each stop shows a source label (Bookable / Suggested place / Independent) | Edits or compares |
| 7 | Save | Taps "Save to My Trips" (sign-in prompt here if a guest) | — | The trip appears in My Trips |
| 8 | Listing detail → Book | Books an included local trip | Price, inclusions, policy, seats | Booking shows as Requested / Confirmed |
| 9 | My Trips → Trip → Today | Uses it during travel | Next stop, leg estimate, offline status, SOS | Navigates the day |

- **Confusion today:** Home opens on generic places; the AI is one of 6 tiles; bookings live under Profile; offline maps are under Missions.
- **Improvement:** marketplace first, Plan tab, everything about one trip in one Trip screen.

## B. Discover hidden places

**Path:** Explore → Hidden gems → filter (region, theme, "less visited") → Place detail (story, sources, how to get there, best time, nearby) → Save, or Add to plan (choose a trip/day).

- **Result:** the place appears in that day's plan, with a transport estimate.
- **Compare:** saved places in My Trips → Saved can be compared side by side (region, visit time, fee if verified).
- **Confusion today:** gems, "Destinations" and "Culture & heritage" are separate tiles with overlapping lists.
- **Improvement:** one Explore with type filters; "Add to plan" on every place.

## C. Traditional Jordanian food

**Path:** Explore → Food → (filter: town, dish such as mansaf / breakfast, vegetarian) → Place detail (restaurant).

The detail shows:
- dishes named by sources
- price band or "not verified"
- hours "as reported"
- Directions / Call / Website
- the allergen note

**For a food experience:** Home → Experiences → Food (cooking with a family, a market walk) → Listing detail → Book.

- **Booking:** restaurants aren't booked in-app unless the restaurant is a partner with a reservation listing; otherwise the screen says "Call to reserve".
- **Confusion today:** "Local food" opens restaurants, plus demo home kitchens in a sub-link.
- **Improvement:** restaurants = places (Explore); food experiences = listings (Home).

## D. Licensed guide

**Path:** Home → Local people (filter: language, region, specialty) → Provider profile → Badge sheet ("Licensed guide · MoTA licence checked [date]") → Private tour listing → Date, time, group size, meeting point → Request → My Trips (Requested → Accepted / Declined).

- **Compare:** up to 3 guides side by side (languages, specialties, price, response time, verified reviews count).
- **Confusion today:** guides shown with fake ratings and a "Verified" label; two different guide screens.
- **Improvement:** one profile; the badge explains itself; reviews only from completed bookings.

## E. Group trip

**Create:** only providers can create group trips (Guide app: Create trip wizard, GD2–GD7).

**Join:** Home → Upcoming local trips → Listing detail (date picker, seats left, min group to run) → seats → Book. The server checks capacity atomically, so there is no overbooking.

**Manage participants:**
- the organizer sees the participant list (Guide app GD8)
- the tourist sees "You + 1 other" on their booking

**Cancellations:**
- The tourist cancels from Booking detail; the refund rule is shown before confirming.
- If the organizer cancels or the minimum isn't reached, everyone is notified with a full refund.

**Confusion today:** packages vs group trips vs experiences.

## F. Already in Jordan

**Path:** Explore → Nearby (location permission explained first) → mixed list (places, restaurants, listings starting today/tomorrow nearby) with a map toggle.

- **Transport:** Explore → Getting around (estimator), or a trip leg card.
- **Without permission:** choose a town manually.

## G. Limited budget

**Path:** Plan → Questionnaire, set total budget + currency (JOD default; display conversion labelled approximate) → the plan shows a budget bar per day.
- **Free activities** are marked "Free".
- **Estimates:** transport and food are estimates with ranges.
- **Bookable listings** show the real price.

**If over budget:** the plan says by how much and offers cheaper swaps; it never hides the gap.

**Also:** Home filter "Under X JOD" on local trips.

## H. Dietary restrictions or allergies

**Setup:** Profile → Preferences → Dietary and allergies (stored privately; used only for planning and shared with an organizer only on a booking where the user ticks "share with organizer").

**In Plan:**
- Allergies are **hard constraints**: listings whose organizer has declared they can't accommodate are excluded.
- Restaurants are **never** marked "safe": the text is "Allergen information not verified — confirm with the restaurant."
- Vegetarian / vegan filter only where sources say so.

**At booking:** a dietary note field goes to the organizer, who confirms "can accommodate" or "can't". A "can't" is shown before payment.

## I. Managing an existing trip

**Path:** My Trips → Trip, with four sections:

| Section | What it does |
|---|---|
| **Overview** | Dates, party, budget, status |
| **Days** | Edit, reorder, remove or add stops; change transport. Booked items are locked — "change via booking" |
| **Map & offline** | Pins for the day, download regions |
| **Bookings** | Each booking with status → Booking detail (cancel, contact, policy, refund status) |

- **Date change:** stops move with the dates; bookings whose date no longer fits are flagged; nothing is auto-cancelled.

## J. Digital Passport

**Visit → stamp:**
1. At a site: Passport → Missions → Visit → live camera (no gallery).
2. The stamp is provisional (pending).
3. It syncs when online.
4. The server verifies it (location + time rules, or admin review).
5. The stamp becomes **official**.

The photo stays private in Trip history.

**Points:**
- stamp 10
- first in region +10
- first of kind +5
- region complete +15

Points are never spent.

- **Levels and challenges:** shown in Passport → Progress.
- **Rewards with real value:** only partner-funded offers (e.g. a discount from a listed provider), shown with terms, redeemed by code at the provider. Until real partners exist, the Rewards area says "Coming with partners" — no fake offers.
