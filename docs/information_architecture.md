# JordanSide — Information architecture (Phase 1 proposal, local-first)

Status: **proposal for your approval.** Nothing has been changed in the app or in Figma yet.

## 1. The organizing rule

Every screen answers one of five tourist questions. Each question has exactly one home.

| Question the tourist has | Home | Contents |
|---|---|---|
| "Who can show me Jordan, and what can I join or book?" | **Home** (the marketplace) | Local trips, experiences and local people: everything bookable that is run by a person |
| "What is there to see, eat and do on my own?" | **Explore** | Places: destinations, hidden gems, restaurants, map, nearby. Nothing here needs booking |
| "Make me a plan" | **Plan** (AI) | Questionnaire → plan → compare with local trips → save |
| "What have I booked or saved, and what's next today?" | **My Trips** | Bookings, saved plans, the day-by-day itinerary, offline pack, trip map |
| "What have I achieved?" | **Passport** | Stamps, points, levels, challenges, rewards, missions |

**Profile** is not a tab. It's the avatar at the top of Home: settings, language, preferences, safety and help.
- **Why:** it's used rarely, and a tab for it pushes out Plan, which is a core path.
- **Alternative considered:** keep Profile as a tab and put Plan only on Home. That was rejected because a plan in progress needs a permanent place.

**The one-line rule:** *people and bookable things → Home; places and free things → Explore.*

### Old vs new navigation

| Today (5 tabs) | Proposed (5 tabs) | What moves |
|---|---|---|
| Home: destinations first, local services in a grid | **Home**: local trips and people first | Destination browsing moves fully to Explore |
| Explore: categories, including Experiences and AI | **Explore**: places only (Destinations · Hidden gems · Food · Map · Nearby) | Experiences and packages move to Home's marketplace |
| Passport | **Plan** (new tab) | AI planner gets a home |
| Trips | **My Trips** | Gains bookings (from Profile), offline maps (from Missions) and the trip map |
| Profile | **Passport** | Profile → Home avatar |

## 2. One source of truth per object

| Object | Single screen | Reached from | Replaces / merges |
|---|---|---|---|
| **Listing** (type: group trip · private tour · experience) | `Listing detail` | Home feed, "All local trips", provider profile, AI plan, search | Packages, Package detail, Experiences, Group trips list cards, D1 Experience |
| **Provider** (type: licensed guide · experience host · business) | `Provider profile` + "What verified means" sheet | Listing detail, Home "Local people", search | Guide details, Guides ranked, Provider profile, Verified sheet, Transport/Food demo lists |
| **Place** (type: destination · hidden gem · restaurant · nature site) | `Place detail` with sections per type | Explore lists, map pins, plan stops, search | Destination, Gem story (kept as a section), Restaurant detail |
| **Booking** | `Booking detail` (status, policy, cancel, contact) | My Trips → Upcoming, notifications | My bookings, D20 booking details |
| **Trip** (a plan, a booked trip, or both) | `Trip` (Overview · Days · Map & offline · Bookings) | My Trips, after saving a plan | Trip details, itinerary E5, offline itinerary E11 |
| **Offline pack** | `Map & offline access` inside a Trip, plus "Download area" from the Explore map | My Trips → Trip, Explore → Map | Missions' offline maps as a separate destination |
| **Passport** | Passport tab | Tab, plus stamp links | — |
| **Search** | One search with typed result groups (Trips · People · Places · Food) | Search bar on Home and Explore | Search, results, filters |

## 3. Navigation guide — where to go for every goal

| Goal | Path | Actions available |
|---|---|---|
| Join a group trip | Home → Upcoming local trips (or "See all") → Listing detail → Organizer (optional) → Choose date & seats → Request / Book → Booking confirmed → My Trips | Filter by date, region, price, language; see seats left; share |
| Book a private guide or tour | Home → Local people → Provider profile → Private tour listing → Date, time, group size → Request → My Trips (status: requested → accepted / declined) | Compare languages, specialties, licence status |
| Book an experience (cooking, craft, village) | Home → Popular experiences → Listing detail → Book | Same booking flow as trips |
| Make my own itinerary | Plan → Questionnaire (3 essential steps + optional) → Plan → Edit days → Save → My Trips | Regenerate a day, replace or remove a stop, swap transport, change budget or dates |
| See matching local trips for my plan | Plan → Plan screen → "Local trips that fit" card → Compare → Book or keep independent | Side-by-side comparison |
| Find a restaurant | Explore → Food → Restaurant (Place detail) → Directions / Call / Website | Filter by town, vegetarian; allergens always say "confirm with restaurant" |
| Find a food experience with locals | Home → Experiences → Food | Booking |
| Find hidden destinations | Explore → Hidden gems → Place detail → Save / Add to plan | Audio story, sources |
| Something near me now | Explore → Nearby (after location permission) | List / map toggle |
| See my bookings | My Trips → Upcoming → Booking detail | Cancel (shows refund rule first), contact organizer |
| Today's plan | My Trips → current trip → Today | Next stop, transport estimate, SOS |
| Download offline maps | My Trips → Trip → Map & offline → choose regions → Download; or Explore → Map → Download this area | Size, progress, update, delete |
| Getting around between towns | My Trips → Trip → Day → leg card → fare estimate; or Explore → Getting around | Estimates with sources |
| Earn and view stamps | Passport → region → stamp; at a site: Passport → Missions → Visit | Pending / official status |
| Rewards | Passport → Rewards | Redeem only real partner offers |
| Profile, language, preferences, privacy | Home avatar → Profile | Edit, language AR/EN, appearance, dietary and accessibility preferences (private), delete account |
| Emergency | Home avatar → Safety; in an active trip, the SOS button in Today | Call numbers (verified list) |
| Become a guide or partner | Profile → "Offer experiences on JordanSide" → role onboarding (Guide / Partner app shell) | Licence and document upload, status |

## 4. Navigation map

```mermaid
flowchart LR
  subgraph Tabs
    H[Home · marketplace]
    E[Explore · places]
    P[Plan · AI]
    T[My Trips]
    PP[Passport]
  end
  H --> LD[Listing detail]
  H --> PR[Provider profile]
  H --> AV[Profile & settings]
  PR --> LD
  LD --> BK[Book / request] --> BC[Booking confirmed] --> T
  E --> PD[Place detail]
  E --> MAP[Map] --> OFF[Download area]
  PD --> P
  P --> Q[Questionnaire] --> PLAN[Generated plan]
  PLAN --> CMP[Compare: local trip vs independent]
  CMP --> LD
  PLAN --> SAVE[Save] --> T
  T --> TRIP[Trip: Overview · Days · Map & offline · Bookings]
  TRIP --> BD[Booking detail]
  TRIP --> OFF
  PP --> MIS[Missions] --> PD
```

## 5. Home — section order

1. Welcome + location chip + search (everything) + avatar.
2. **Upcoming local trips.** Cards show destination, date, price per person, seats left, organizer and verification badge. **Real published listings only.** In demo mode, cards carry a DEMO tag.
3. **Local people.** Licensed guides and hosts: specialty, languages, badge.
4. **Popular experiences**, by category: food, culture and craft, nature and adventure, desert, villages, workshops.
5. **Plan your own trip.** A secondary card: "AI builds a day-by-day plan and shows local trips that fit."
6. **Explore Jordan.** Three tiles (Hidden gems · Destinations · Nearby) that switch to the Explore tab; no duplicated lists.
7. **Continue your trip** appears only when the user has a saved plan or a booking, and then moves to the top.

**Duplication rule:** a listing appears in at most one Home section. Section 2 is dated group trips; section 4 is undated experiences.

## 6. Provider verification — what a badge means

Based on research:
- All tourist guides in Jordan need a Ministry of Tourism and Antiquities licence (Airbnb's Jordan host guidance).
- Practising a tourism profession without approval is an offence (JSTA via Jordan Times).
- Home meal preparation for payment needs a municipal licence with JFDA approval under the 2024 home-food instructions (Airbnb).
- Law No. 9 of 2024 moved tourism professions to "ministerial approval" (FAOLEX).

| Category | May publish | Checked by JordanSide admin | Badge text |
|---|---|---|---|
| Licensed tourist guide | Guided group trips, private tours | Identity + MoTA guide licence (number, expiry, card photo), re-checked at expiry | "Licensed guide · licence checked [date]" |
| Tourism business (agency, camp, activity operator, restaurant) | Trips, activities and services under the business | Commercial registration + tourism approval/licence where required | "Approved business · documents checked [date]" |
| Local experience host | Only non-guiding experiences at a licensed venue, or run together with a licensed guide/business. **Exact legal scope needs confirmation from MoTA before launch** | Identity + the venue's or partner's licence | "Identity verified · hosted with [licensed partner]" |
| Unverified | Nothing public | — | Not shown to tourists |

**Decision (2026-12-10, approved by the product owner):** no provider is visible to tourists unless **all** of these are true:
1. The provider created a JordanSide account in the provider role (guide or partner).
2. They uploaded the required documents in the app. For guides, this includes the MoTA guide licence and ID.
3. A JordanSide admin reviewed the documents and approved the account.

Verification is JordanSide's own approval process, recorded with who approved and when. Expired licences return the account to review.

The badge always opens a sheet saying **what was checked, when, and what it doesn't mean** (e.g. "we don't guarantee quality; reviews come only from completed bookings").

## 7. Offline maps — what is offline and what is not

| Capability | Plan | Honest label |
|---|---|---|
| Offline map display | Vector PMTiles per region (Amman, North, Dead Sea, Petra/South, Wadi Rum/Aqaba), generated from OpenStreetMap; hosted by JordanSide (storage + CDN) and downloaded into the app | "Offline map" |
| Offline place and itinerary info | Trip JSON cached on the device (stops, meeting points, organizer contact, essential numbers) | "Available offline" |
| Offline routing / turn-by-turn | **Not planned for V1.** "Open in Google Maps / Apple Maps" when online | "Directions need a connection" |

**Licensing:** OSM-derived tiles are ODbL, and apps must show "© OpenStreetMap" visibly (Protomaps licensing guide). PMTiles can be read from a local file (MapLibre docs), and a flutter_map PMTiles provider exists (`vector_map_tiles_pmtiles`, MIT).

**Production rule:** the public `tile.openstreetmap.org` URL stays development-only. Production must build with `JORDANSIDE_TILE_URL` set, or a CI check fails.

## 8. Merge and remove plan (no deletion before approval)

| Current | Fate |
|---|---|
| `packages_screen`, `package_details_screen`, `experiences_screen`, `group_trips_screen` cards | → one `Listings` list + `Listing detail` |
| `guides_screen`, `guide_details_screen`, `provider_details_screen`, verification sheet | → `Provider profile` |
| `local_food_screen`, `transport_screen` (fictional) | → partner listings (category food / transport); fictional data stays only in DEMO seed |
| `LocalServicesGrid` on Home | → removed from Home; replaced by sections 3–4 |
| `DiscoverNav` legacy bar | → removed; all navigation through `RootShell` |
| `ai_planner_screen` / `ai_plan_screen` | → Plan tab, rebuilt |
| `offline_maps_screen` (Missions) | → `Map & offline access`, reused in the Trip and the Explore map |
| `my_bookings_screen` | → My Trips → Upcoming / Booking detail |

Files are removed only after you approve each one, as you asked.
