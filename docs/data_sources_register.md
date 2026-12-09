# JordanSide — Data dictionary & source register (Phase 3)

Status (2026-12-10):
- **Structured catalogues** exist in code and are used by the planning engine.
- **No scraping** was done.
- **No dataset was bought or downloaded.**

## 1. Where the data lives

| Dataset | File | Records | Provenance |
|---|---|---|---|
| Places for planning | `lib/features/planner/engine/planner_catalog.dart` | 19 | Same ids as the Digital Passport stamps. Two stamps (Qusayr Amra, As-Salt) are excluded because the app has no town model for them |
| Restaurants | `lib/features/food/data/restaurant_catalog.dart` | 22 | Each record has 1–3 source URLs; checked 2026-12-01 |
| Transport fares & tariff | `lib/features/transport/data/transport_estimator.dart` | Tariff + 2 JETT fares + 1 private-driver range | LTRC tariff (as reported), JETT, visitpetra.jo, Wego |
| Marketplace listings | `lib/features/planner/engine/demo_marketplace.dart` | 3 | **DEMO only.** Not real. Real listings come from approved providers via the backend |
| Planner evaluation | `data/eval/planner_eval_cases.json` | 108 cases (98 engine, 10 parser) + 6 fixture listings | Written for testing; fixtures are not real offers |

## 2. Field rules (data dictionary)

### Places (`PlannerPlace`)

| Field | Meaning | Verification class |
|---|---|---|
| `id` | Stable id = passport stamp id | — |
| `nameEn` / `nameAr` | Display names | Reported (common names) |
| `town` | Nearest modelled town (`JordanTown`) | Reported |
| `interests` | Editorial tags for matching | **Editorial**, not a factual claim |
| `visitMinutesEstimate` | Planning time on site | **Estimated**; always labelled |
| `fee` | Entry fee | **Unknown** until a source is recorded. Never filled with a guess |
| `lessVisited` | Hidden-gem flag | Editorial |

### Restaurants

Fields and rules are in the file header:
- Dishes appear only when named by a source.
- Prices are shown only as a price band from a source.
- Hours and phone are labelled "as reported".
- An Arabic name is shown only if a source gives one.

### Costs (`Cost.basis`)

| Basis | Meaning |
|---|---|
| `listingPrice` | The organizer's real price (in production) / fixture price (in tests) |
| `publishedFare` | Fare reported by a source for that route |
| `tariffEstimate` | Official tariff × estimated distance |
| `sourceRange` | Range quoted by a travel source |
| `unknown` | Not verified; the UI says so |

### Marketplace (production)

See `backend_integration_audit.md` §4:
- provider
- provider_verification
- listing
- listing_session
- booking
- payment
- commission_rule
- …

`commission_bps` is stored but **not visible to the ranker**: `ListingFeatures` has no such field. This is enforced by a test.

## 3. Pipeline (how records should be added)

1. **Collect** from an allowed source: an official site, the organization's own site, or a reputable guide. Record URL, organization and date.
2. **Check usage rights.** Facts (name, town, opening status) can be restated. Don't copy descriptions, photos or menus. Open data must have a compatible licence (e.g. OpenStreetMap = ODbL with attribution).
3. **Normalize:**
   - Arabic and English names
   - town from `JordanTown`
   - prices in JOD with a `basis`
   - dates as ISO
4. **Deduplicate** by normalized name + town.
5. **Classify** each field as verified / reported / estimated / unknown.
6. **Review:** an admin approves the record in the Admin app ("Places & sources"). The record stores `checked_on` and `checked_by`.
7. **Re-check** on a schedule: fares every 6 months, hours every 3 months, licences at expiry.

## 4. Source register (organizations)

| Source | Used for | Notes on use |
|---|---|---|
| Ministry of Tourism & Antiquities / Tourism Law (FAOLEX, Airbnb Jordan host guidance) | Provider categories, licence rules | Legal facts only |
| Jordan Times (JSTA warning) | Unlicensed-organizer risk | Cited, not copied |
| LTRC (via petra.gov.jo / visitpetra.jo) | Taxi tariff | Reported numbers, labelled |
| JETT, Wego | Bus fares and schedule | "Reported", with check-with-JETT note |
| The World's 50 Best Discovery, Lonely Planet, Culture Trip, Migrationology, OpenTable, Rexby, AFAR … | Restaurant facts (per-record URLs) | Dishes / price band only |
| OpenStreetMap | Map tiles (development) | ODbL attribution shown; production needs its own tile host |
| Protomaps / PMTiles (planned) | Offline vector maps | Tiles derived from OSM: ODbL attribution required |
