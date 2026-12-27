import 'package:flutter/foundation.dart';

/// Base map styles used by the app (MapTiler style ids).
enum MapStyle {
  /// Everyday street map, light.
  streets('streets-v2'),

  /// Street map for dark mode.
  streetsDark('streets-v2-dark'),

  /// Terrain, contours and footpaths for hiking and outdoor layers.
  outdoor('outdoor-v2');

  const MapStyle(this.mapTilerId);
  final String mapTilerId;
}

/// Where map tiles come from in this build.
enum MapTileSource {
  /// MapTiler Cloud with a key passed at build time (the production choice).
  mapTiler,

  /// OpenFreeMap: free vector maps built from OpenStreetMap data, with no key.
  /// Its terms allow use in apps. This is the default when no key is given.
  openFreeMap,

  /// A tile URL passed with `--dart-define=JORDANSIDE_TILE_URL=...`.
  custom,

  /// The volunteer-run OpenStreetMap tile server. Development builds only:
  /// its usage policy forbids distributing an app that relies on it.
  developmentOsm,

  /// Release build without a key and with the open map turned off: the app shows an honest "map unavailable"
  /// state with a list fallback instead of tiles.
  notConfigured,
}

/// Map provider settings, read from compile-time defines.
///
/// The MapTiler key is a *client* key. It is never committed: pass it with
/// `--dart-define=MAPTILER_KEY=...` or `--dart-define-from-file=maps.local.json`
/// (git-ignored) and restrict it to the app's bundle ids and web origins in
/// the MapTiler dashboard. See `docs/maps_provider.md`.
@immutable
class MapConfig {
  const MapConfig({
    this.mapTilerKey = '',
    this.customTileUrl = '',
    this.openMap = true,
    this.isRelease = kReleaseMode,
  });

  factory MapConfig.fromEnvironment() => const MapConfig(
        mapTilerKey: String.fromEnvironment('MAPTILER_KEY'),
        customTileUrl: String.fromEnvironment('JORDANSIDE_TILE_URL'),
        openMap: bool.fromEnvironment('JORDANSIDE_OPEN_MAP', defaultValue: true),
      );

  /// The config used by the app. Tests may replace it.
  static MapConfig current = MapConfig.fromEnvironment();

  final String mapTilerKey;
  final String customTileUrl;

  /// Use OpenFreeMap when there is no key and no tile URL.
  final bool openMap;
  final bool isRelease;

  static const String _osmUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  MapTileSource get source {
    if (mapTilerKey.trim().isNotEmpty) return MapTileSource.mapTiler;
    if (customTileUrl.trim().isNotEmpty) return MapTileSource.custom;
    if (openMap) return MapTileSource.openFreeMap;
    if (!isRelease) return MapTileSource.developmentOsm;
    return MapTileSource.notConfigured;
  }

  bool get isAvailable => source != MapTileSource.notConfigured;

  /// Whether the map runs on tiles that must not ship to users.
  bool get isDevelopmentOnly => source == MapTileSource.developmentOsm;

  /// Raster tile template for flutter_map. `{r}` becomes `@2x` on
  /// high-density screens when the layer enables retina mode.
  /// Returns null when no map is available, or when it is a vector map
  /// (see [vectorStyleUrl]).
  String? tileUrl(MapStyle style) => switch (source) {
        MapTileSource.mapTiler =>
          'https://api.maptiler.com/maps/${style.mapTilerId}/256/{z}/{x}/{y}{r}.png?key=${Uri.encodeQueryComponent(mapTilerKey.trim())}',
        MapTileSource.openFreeMap => null,
        MapTileSource.custom => customTileUrl.trim(),
        MapTileSource.developmentOsm => _osmUrl,
        MapTileSource.notConfigured => null,
      };

  /// Style of the vector map, or null when the map is made of raster tiles.
  String? vectorStyleUrl(MapStyle style) => source != MapTileSource.openFreeMap ? null : openMapStyleUrl(style);

  /// The OpenFreeMap style. Maps saved on the device always use it, whatever
  /// provider this build uses online.
  static String openMapStyleUrl(MapStyle style) =>
      'https://tiles.openfreemap.org/styles/${style == MapStyle.streetsDark ? 'fiord' : 'liberty'}';

  static const openMapAttributions = ['OpenFreeMap', '© OpenMapTiles', '© OpenStreetMap contributors'];

  /// Whether the tile URL supports the `{r}` retina placeholder.
  bool get supportsRetina => source == MapTileSource.mapTiler;

  /// Attribution lines required by the tile provider's terms.
  List<String> get attributions => switch (source) {
        MapTileSource.mapTiler => const ['© MapTiler', '© OpenStreetMap contributors'],
        MapTileSource.openFreeMap => openMapAttributions,
        MapTileSource.custom => const ['© OpenStreetMap contributors'],
        MapTileSource.developmentOsm => const ['© OpenStreetMap contributors'],
        MapTileSource.notConfigured => const [],
      };

  /// Safe description for logs and debug screens. Never includes the key.
  @override
  String toString() => 'MapConfig(source: ${source.name})';
}
