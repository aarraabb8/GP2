# Maps — provider decision and setup

## Current default (26 Dec 2026): OpenFreeMap, no key and no account

The app shows a real map in every build. `lib/features/map/widgets/open_map_layer.dart` draws OpenFreeMap's vector styles (`liberty` in light, `fiord` in dark) with the package `flutter_map_vector_tiles`. Place names follow the app language.

- Terms: https://openfreemap.org/tos/. Free to use in apps, offered "as is" with no guarantee. Attribution is required and is shown on the map.
- A MapTiler key, when given as below, still wins. Keep it as plan B in case OpenFreeMap is slow or down.
- `--dart-define=JORDANSIDE_OPEN_MAP=false` switches OpenFreeMap off and gives back the older behaviour described below.
- When the style cannot be loaded, the map shows the same failure state as before, with Retry and Show as list.
- Destinations from the server that have coordinates are on the map (`MapPoints.withDestinations`), and each place page has its own small map.
- **Offline trip maps work since 27 Dec 2026.** A traveller downloads the road of a trip, its stops and the stamp places near it, and the map then opens with no internet. The terms allow this for one download started by a user, up to 3,000 tiles and 50 MB, four requests at a time, with a User-Agent that names the app. `OfflineMaps` keeps to those limits.
  - What to save: `lib/features/map/data/trip_map_tiles.dart`. Download, pause, continue, remove: `trip_map_store.dart`. Files on the device: `lib/core/maps/offline/` (app folder on phones, Cache Storage in a browser, which needs https or localhost).
  - The roads come with the app (`trip_roads.g.dart`), made once from OpenStreetMap by `node tool/maps/build_routes.js`. The line does not guide turn by turn.
  - Real sizes: Amman, Petra and Wadi Rum 23 MB (1310 tiles, about 35 seconds on the PC), Amman alone 17 MB.
  - The older region downloads (MBTiles, `offline_map_store.dart`) are still off and wait for hosted files.

The rest of this file is the decision of 12 Dec 2026, kept for the comparison and for the MapTiler setup.


## Decision: MapTiler Cloud, rendered with flutter_map (raster tiles)

| Option | Jordan / outdoor | Flutter mobile | Flutter Web | Free tier | Offline | Verdict |
|---|---|---|---|---|---|---|
| **MapTiler Cloud** | OSM data, good in Jordan; `outdoor-v2` style shows contours and footpaths | yes (flutter_map, already a dependency) | yes (CORS enabled) | Free plan: non-commercial and R&D only, 5k sessions / 100k requests a month, hard stop; Flex from about $30/month for commercial use | Offline packages are licensed separately (MapTiler Data/Server); not on the Cloud free plan | **Chosen** |
| Mapbox | good; Outdoors style | official SDK is mobile-only (no Flutter Web) | GL JS only | 25k mobile MAU, 50k web loads | SDK offline, billed per tile | Strong, but loses Flutter Web and would need a second renderer |
| Google Maps | strong POIs, weak trails | yes | yes (Dynamic Maps billed) | 10k dynamic map loads/month; mobile SDK no-cost | caching against terms | Poor for hiking; strict terms on reuse |
| OSM tile.openstreetmap.org | — | — | — | volunteer-run; distributing an app on it is forbidden; offline download forbidden | no | **Development only** |

Why MapTiler: it covers Jordan and outdoor use, keeps one renderer for Android, iOS and Web, needs no new package, and offers geocoding. Its routing API was still in beta in mid-2026, so the app draws straight lines between planner stops and says so in the UI.

## Configuration (no key in source or Git)

1. Create a MapTiler account. Make a **client key** restricted to the app's bundle ids and the web origins you use.
2. Copy `tool/maps.local.example.json` to `maps.local.json` in the project root. That name is git-ignored. Put the key in it.
3. Run with `flutter run --dart-define-from-file=maps.local.json`. `tool/run_demo_web.bat` adds this automatically when the file exists.
4. For CI or release builds, pass `--dart-define=MAPTILER_KEY=...` from a secret store.

How the map behaves in each build:

- **No key, debug build:** the OSM tile server is used, with a visible "Development map tiles" badge.
- **No key, release build:** the map shows an honest "Map isn't available in this build" state with a list fallback. It never falls back to OSM.
- A client key is visible to anyone who inspects the app. That is normal for map tiles. The protection is the origin and bundle restriction in the MapTiler dashboard and a usage cap.

**Attribution** ("© MapTiler © OpenStreetMap contributors") is always shown through `RichAttributionWidget` and links to the copyright pages.

## What is implemented in code

- `lib/core/maps/map_config.dart`: provider config, styles (streets, streets-dark, outdoor), attribution, and the no-key rules above.
- `lib/features/map/widgets/js_map.dart`: shared interactive map. It handles:
  - light and dark tiles;
  - category markers with a selected state;
  - user location dot, route line, numbered stops and approximate-area circles;
  - the tile-failure state with Retry and Show as list;
  - the not-configured state.
- `lib/features/map/screens/explore_map_screen.dart` (Figma MP1–MP5, MP7):
  - filters, built only from categories that have data;
  - a marker preview that opens the stamp detail or the restaurants screen;
  - directions for exact places only;
  - a location rationale before the OS prompt;
  - a manual area picker when location is denied, denied permanently, or switched off;
  - a list fallback sorted by distance.
- Planner map (`plan_route_map.dart`, Figma PL7): plan towns in order, a line between them, and demo listings near the stops (demo session only).
- Discovery map: the region's stamp points now appear on a real map. Tapping a point opens its sheet.
- `MeetingPoint` + `MeetingPointPicker` (Figma G11): tap the map to place the pin, then choose "approximate area only". The public point snaps to a deterministic ~500 m grid.

## Deferred, and why

- **Offline maps with MapTiler.** Not implemented; offline maps use OpenFreeMap (see the top of this file). Offline needs a MapTiler offline/data licence plus a storage package; FMTC has no Web support. The OSM server forbids offline download.
- **Hiking trails and camps layers.** No verified dataset yet, so those filters are hidden. The `outdoor` style is ready for when one exists.
- **Persisting meeting points.** The provider listing editor is not connected to Supabase (the backend is owned by the GP1 team). The picker and privacy rule exist; saving waits for the listings table.
- **Routing and geocoding search.** MapTiler routing is in beta. Geocoding search can be added when the key is set up (Flex plan for commercial use).
