/// Tunable rules for Offline Discovery Missions.
///
/// The client uses these values only to guide the traveller (enable or disable
/// the shutter, explain what is missing). The authoritative values live on the
/// server in `public.discovery_points` (`radius_m`, `max_accuracy_m`) and are
/// re-checked by `submit_discovery_visit()`; the client can never award a stamp.
class MissionConfig {
  const MissionConfig({
    this.visitRadiusMeters = 150,
    this.maxAccuracyMeters = 50,
    this.locationTimeout = const Duration(seconds: 20),
    this.maxFixAge = const Duration(seconds: 30),
    this.photoBucket = 'mission-photos',
    this.maxPhotoBytes = 10 * 1024 * 1024,
    this.localPhotoRetention = const Duration(days: 30),
    this.firstRetryDelay = const Duration(seconds: 30),
    this.maxRetryDelay = const Duration(minutes: 30),
    this.mapBaseUrl = const String.fromEnvironment('JORDANSIDE_MAP_BASE_URL'),
    this.mapsEnabled = const bool.fromEnvironment('JORDANSIDE_MAPS'),
  });

  /// A visit counts within this distance of a discovery point (Figma spec).
  final double visitRadiusMeters;

  /// GPS accuracy needed before the shutter unlocks (Figma spec: ±50 m).
  final double maxAccuracyMeters;

  /// How long to wait for the single location fix taken at capture.
  final Duration locationTimeout;

  /// A cached fix older than this is not used as capture evidence.
  final Duration maxFixAge;

  /// Private Supabase Storage bucket for mission photos.
  final String photoBucket;

  /// Largest photo the bucket accepts (matches the bucket's file_size_limit).
  final int maxPhotoBytes;

  /// Local photo copies are removed only after the server has received the
  /// photo, recorded a final result, and this much time has passed. Trip
  /// History then shows the private copy through a short-lived signed URL.
  final Duration localPhotoRetention;

  final Duration firstRetryDelay;
  final Duration maxRetryDelay;

  /// Where offline map files (`manifest.json` + `<region>.mbtiles`) are
  /// hosted. Empty until JordanSide hosts its own map files; set it with
  /// `--dart-define=JORDANSIDE_MAP_BASE_URL=https://…/offline-maps`.
  final String mapBaseUrl;

  /// MAPS ARE DEFERRED. Map rendering (and the native-only MBTiles/SQLite
  /// reader it needs) is not part of the app yet, so offline map downloads
  /// stay off unless explicitly enabled for development.
  final bool mapsEnabled;

  bool get mapsHosted => mapsEnabled && mapBaseUrl.trim().isNotEmpty;

  /// Exponential back-off for failed uploads: 30 s, 1 min, 2 min … 30 min.
  Duration retryDelay(int attempts) {
    if (attempts <= 1) return firstRetryDelay;
    final ms = firstRetryDelay.inMilliseconds * (1 << (attempts - 1).clamp(0, 16));
    return ms > maxRetryDelay.inMilliseconds ? maxRetryDelay : Duration(milliseconds: ms);
  }

  static const MissionConfig standard = MissionConfig();
}
