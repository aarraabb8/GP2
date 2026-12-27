# Offline map files for Discovery Missions

> **27 Dec 2026:** offline maps in the app no longer need the files described
> here. Trips and regions are downloaded from OpenFreeMap, see
> `docs/maps_provider.md`. `build_routes.js` in this folder makes the roads.

> **Status: DEFERRED (2026-11-21).** Map rendering is not part of the app
> yet. `flutter_map`, `flutter_map_mbtiles`, `mbtiles` (and with it
> `sqlite3`) were removed from `pubspec.yaml` because the MBTiles/SQLite
> reader broke the Flutter Web build. Map screens show a "Maps are coming
> soon" placeholder; downloads are off unless built with
> `--dart-define=JORDANSIDE_MAPS=true`. When maps return, put the native-only
> MBTiles reader behind a conditional import (`if (dart.library.io)`) so it
> never enters the web build. The plan below still applies.

The app renders downloaded maps fully offline with
[`flutter_map`](https://pub.dev/packages/flutter_map) +
[`flutter_map_mbtiles`](https://pub.dev/packages/flutter_map_mbtiles).
Each region is one **raster MBTiles** file (PNG/JPEG/WebP tiles in SQLite)
that JordanSide builds and hosts itself.

## Licensing decision

* **Data:** OpenStreetMap, © OpenStreetMap contributors, under the
  [ODbL 1.0](https://www.openstreetmap.org/copyright). Rendered tiles are a
  "Produced Work": they may be distributed and used offline as long as the
  map shows *"© OpenStreetMap contributors"* (the app shows it on the map
  and on the Downloaded maps screen).
* **Not allowed:** bulk-downloading or pre-caching tiles from
  `tile.openstreetmap.org` (OSMF Tile Usage Policy). The app never contacts
  OSM tile servers.
* **Alternative:** a commercial provider whose licence explicitly permits
  offline storage (e.g. MapTiler/Stadia/Thunderforest offline plans, or
  Mapbox with its offline SDK). That needs an account and changes the
  attribution text.

## Building a region file (one-off, on a computer)

1. Download the Jordan extract from Geofabrik:
   `https://download.geofabrik.de/asia/jordan-latest.osm.pbf` (ODbL).
2. Render raster tiles for the region's bounding box (the boxes are in
   `lib/features/missions/data/mission_catalog.dart`), zoom 10–17, with any
   open renderer and a JordanSide style, e.g.
   * Planetiler → vector MBTiles → `tileserver-gl` / `maplibre-native`
     render to a raster MBTiles, or
   * TileMill / Maperitive exporting MBTiles.
3. Check the file: `format` metadata must be `png`, `jpg` or `webp`
   (the app rejects vector `pbf` files), and `bounds` should match the box.
4. `sha256sum petra.mbtiles` and note the byte size.

Expected sizes at z10–17 are roughly 40–150 MB per region.

## Hosting

Upload the files and a `manifest.json` to any HTTPS static host that
supports HTTP `Range` requests (needed for resuming interrupted downloads):
a **public** Supabase Storage bucket such as `offline-maps` works (these
files are public map data — mission photos stay in the separate private
`mission-photos` bucket), as does a CDN.

`manifest.json`:

```json
{
  "regions": [
    { "id": "petra", "version": 1, "bytes": 148897792,
      "file": "petra-v1.mbtiles", "sha256": "…" }
  ]
}
```

Bump `version` and upload a new file name to publish an update; the app
shows "Update available" and replaces the file only after the new one is
fully downloaded and verified.

Then build the app with the base URL:

```
flutter run --dart-define=JORDANSIDE_MAP_BASE_URL=https://<project>.supabase.co/storage/v1/object/public/offline-maps
```

Until this is set, the Offline maps screen says that map files are not
hosted yet and disables downloads — it never shows a placeholder as a map.
