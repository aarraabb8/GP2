import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mission_catalog.dart';
import '../mission_config.dart';

/// Lifecycle of one region's offline map (Figma "Offline/Region Row").
enum MapPhase {
  /// JordanSide does not host map files yet (no base URL configured).
  notHosted,

  /// Hosted, not on this phone.
  available,
  downloading,

  /// Stopped by the traveller or interrupted; the partial file is kept and
  /// the download resumes where it stopped.
  paused,
  failed,
  downloaded,

  /// Downloaded, and a newer version is hosted.
  updateAvailable,
}

enum MapFailure { network, storage, corrupt, server }

/// One entry of the hosted `manifest.json`.
@immutable
class MapManifestEntry {
  const MapManifestEntry({required this.id, required this.version, required this.bytes, required this.file, this.sha256});
  final String id, file;
  final int version, bytes;
  final String? sha256;

  factory MapManifestEntry.fromJson(Map<String, Object?> j) => MapManifestEntry(
        id: j['id']! as String,
        version: (j['version']! as num).toInt(),
        bytes: (j['bytes']! as num).toInt(),
        file: j['file']! as String,
        sha256: j['sha256'] as String?,
      );

  Map<String, Object?> toJson() => {'id': id, 'version': version, 'bytes': bytes, 'file': file, 'sha256': sha256};
}

/// A map file installed on this phone.
@immutable
class InstalledMap {
  const InstalledMap({required this.version, required this.bytes, required this.installedAt, this.lastOpenedAt});
  final int version, bytes;
  final DateTime installedAt;
  final DateTime? lastOpenedAt;

  InstalledMap opened(DateTime at) =>
      InstalledMap(version: version, bytes: bytes, installedAt: installedAt, lastOpenedAt: at);

  Map<String, Object?> toJson() => {
        'version': version,
        'bytes': bytes,
        'installedAt': installedAt.toIso8601String(),
        'lastOpenedAt': lastOpenedAt?.toIso8601String(),
      };

  factory InstalledMap.fromJson(Map<String, Object?> j) => InstalledMap(
        version: (j['version']! as num).toInt(),
        bytes: (j['bytes']! as num).toInt(),
        installedAt: DateTime.parse(j['installedAt']! as String),
        lastOpenedAt: j['lastOpenedAt'] == null ? null : DateTime.parse(j['lastOpenedAt']! as String),
      );
}

@immutable
class RegionMapState {
  const RegionMapState({
    required this.phase,
    this.received = 0,
    this.total = 0,
    this.failure,
    this.installed,
    this.manifest,
  });

  final MapPhase phase;
  final int received, total;
  final MapFailure? failure;
  final InstalledMap? installed;
  final MapManifestEntry? manifest;

  double get progress => total <= 0 ? 0 : (received / total).clamp(0, 1);
  bool get isOnPhone => installed != null;
}

/// Checks a finished download is a readable raster MBTiles file.
typedef MapFileValidator = Future<bool> Function(File file);

/// Checks the file is an SQLite database (MBTiles is SQLite) by its
/// 16-byte header. Reading tile metadata needs an SQLite driver, which is
/// deferred with the rest of the map feature; add a full MBTiles check when
/// map rendering is implemented (native platforms only).
Future<bool> validateMapFileHeader(File file) async {
  RandomAccessFile? raf;
  try {
    raf = await file.open();
    final header = await raf.read(16);
    return ascii.decode(header.sublist(0, 15), allowInvalid: true) == 'SQLite format 3' && header[15] == 0;
  } catch (e) {
    debugPrint('Offline map failed validation: $e');
    return false;
  } finally {
    await raf?.close();
  }
}

class _CancelToken {
  bool cancelled = false;
}

/// Downloads, verifies, stores and removes offline region maps.
///
/// Files are raster MBTiles produced and hosted by JordanSide from
/// OpenStreetMap data (ODbL) — never bulk-downloaded from
/// tile.openstreetmap.org. See `tool/maps/README.md`.
class OfflineMapStore extends ChangeNotifier {
  OfflineMapStore({
    this.config = MissionConfig.standard,
    http.Client? httpClient,
    Future<Directory> Function()? rootDir,
    MapFileValidator? validator,
    DateTime Function()? clock,
  })  : _http = httpClient ?? http.Client(),
        _rootDir = rootDir ?? getApplicationSupportDirectory,
        _validate = validator ?? validateMapFileHeader,
        _clock = clock ?? DateTime.now;

  static OfflineMapStore instance = OfflineMapStore();

  final MissionConfig config;
  final http.Client _http;
  final Future<Directory> Function() _rootDir;
  final MapFileValidator _validate;
  final DateTime Function() _clock;

  static const _installedKey = 'offline_maps_installed';
  static const _manifestKey = 'offline_maps_manifest';
  static const _wifiOnlyKey = 'offline_maps_wifi_only';
  static const _autoUpdateKey = 'offline_maps_auto_update';

  Directory? _dir;
  bool _loaded = false;
  final Map<String, InstalledMap> _installed = {};
  final Map<String, MapManifestEntry> _manifest = {};
  final Map<String, RegionMapState> _transient = {};
  final Map<String, _CancelToken> _active = {};
  bool _wifiOnly = true;
  bool _autoUpdate = false;
  DateTime _lastNotify = DateTime.fromMillisecondsSinceEpoch(0);

  bool get wifiOnly => _wifiOnly;
  bool get autoUpdate => _autoUpdate;
  bool get hosted => config.mapsHosted;

  Future<Directory> _mapsDir() async {
    if (_dir != null) return _dir!;
    final root = await _rootDir();
    final d = Directory('${root.path}${Platform.pathSeparator}offline_maps');
    await d.create(recursive: true);
    return _dir = d;
  }

  File _finalFile(String id) => File('${_dir!.path}${Platform.pathSeparator}$id.mbtiles');
  File _partFile(String id, int version) => File('${_dir!.path}${Platform.pathSeparator}$id-v$version.part');

  /// The installed map file for [id], or null.
  File? fileFor(String id) => _installed.containsKey(id) && _dir != null ? _finalFile(id) : null;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    if (kIsWeb) return; // maps are only kept on phones
    await _mapsDir();
    final prefs = await SharedPreferences.getInstance();
    _wifiOnly = prefs.getBool(_wifiOnlyKey) ?? true;
    _autoUpdate = prefs.getBool(_autoUpdateKey) ?? false;
    try {
      final raw = prefs.getString(_installedKey);
      if (raw != null) {
        final m = jsonDecode(raw) as Map<String, Object?>;
        for (final e in m.entries) {
          final file = _finalFile(e.key);
          if (await file.exists()) {
            _installed[e.key] = InstalledMap.fromJson(Map<String, Object?>.from(e.value! as Map));
          }
        }
      }
      final man = prefs.getString(_manifestKey);
      if (man != null) _readManifest(jsonDecode(man) as Map<String, Object?>);
    } on FormatException catch (e) {
      debugPrint('Offline map registry unreadable: $e');
    }
    // Partial files left by an interrupted download resume later.
    for (final r in MissionCatalog.regions) {
      final m = _manifest[r.id];
      if (m == null) continue;
      final part = _partFile(r.id, m.version);
      if (await part.exists()) {
        _transient[r.id] = RegionMapState(
          phase: MapPhase.paused,
          received: await part.length(),
          total: m.bytes,
          manifest: m,
          installed: _installed[r.id],
        );
      }
    }
    notifyListeners();
  }

  void _readManifest(Map<String, Object?> json) {
    _manifest.clear();
    for (final e in (json['regions'] as List? ?? const [])) {
      final entry = MapManifestEntry.fromJson(Map<String, Object?>.from(e as Map));
      _manifest[entry.id] = entry;
    }
  }

  /// Fetches the hosted manifest (sizes, versions, checksums). Safe offline:
  /// the cached copy is kept.
  Future<bool> refreshManifest() async {
    await ensureLoaded();
    if (!hosted) return false;
    try {
      final res = await _http
          .get(Uri.parse('${_base()}/manifest.json'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return false;
      final json = jsonDecode(res.body) as Map<String, Object?>;
      _readManifest(json);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_manifestKey, jsonEncode(json));
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Offline map manifest not refreshed: $e');
      return false;
    }
  }

  String _base() => config.mapBaseUrl.endsWith('/')
      ? config.mapBaseUrl.substring(0, config.mapBaseUrl.length - 1)
      : config.mapBaseUrl;

  RegionMapState stateOf(String id) {
    final t = _transient[id];
    if (t != null) return t;
    final installed = _installed[id];
    final m = _manifest[id];
    if (installed != null) {
      final newer = m != null && m.version > installed.version;
      return RegionMapState(
        phase: newer ? MapPhase.updateAvailable : MapPhase.downloaded,
        installed: installed,
        manifest: m,
        total: installed.bytes,
        received: installed.bytes,
      );
    }
    if (!hosted) return const RegionMapState(phase: MapPhase.notHosted);
    return RegionMapState(phase: MapPhase.available, manifest: m, total: m?.bytes ?? 0);
  }

  /// Total size of installed maps.
  int get mapBytes => _installed.values.fold(0, (a, m) => a + m.bytes);

  Map<String, InstalledMap> get installed => Map.unmodifiable(_installed);

  Future<void> setWifiOnly(bool v) async {
    _wifiOnly = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool(_wifiOnlyKey, v);
  }

  Future<void> setAutoUpdate(bool v) async {
    _autoUpdate = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool(_autoUpdateKey, v);
  }

  void _set(String id, RegionMapState s, {bool force = true}) {
    final previous = _transient[id];
    _transient[id] = s;
    final now = _clock();
    // Throttle UI rebuilds, but never hide real progress: notify at least
    // every 120 ms, on every whole-percent step, and always at 100 %.
    final step = previous == null ||
        previous.phase != s.phase ||
        (s.progress * 100).floor() != (previous.progress * 100).floor() ||
        s.received >= s.total;
    if (force || step || now.difference(_lastNotify) > const Duration(milliseconds: 120)) {
      _lastNotify = now;
      notifyListeners();
    }
  }

  void _clear(String id) {
    _transient.remove(id);
    notifyListeners();
  }

  /// Starts (or resumes) downloading a region. Completes when the download
  /// ends, fails or is paused; the outcome is in [stateOf].
  Future<void> download(String id) async {
    await ensureLoaded();
    if (_active.containsKey(id)) return;
    if (!hosted) return;
    if (_manifest[id] == null) await refreshManifest();
    final entry = _manifest[id];
    if (entry == null) {
      _set(id, RegionMapState(phase: MapPhase.failed, failure: MapFailure.server, installed: _installed[id]));
      return;
    }
    final token = _active[id] = _CancelToken();
    final part = _partFile(id, entry.version);
    var offset = await part.exists() ? await part.length() : 0;
    _set(id, RegionMapState(phase: MapPhase.downloading, received: offset, total: entry.bytes, manifest: entry, installed: _installed[id]));

    RandomAccessFile? raf;
    try {
      if (offset < entry.bytes) {
        final req = http.Request('GET', Uri.parse('${_base()}/${entry.file}'));
        if (offset > 0) req.headers['Range'] = 'bytes=$offset-';
        final res = await _http.send(req).timeout(const Duration(seconds: 30));
        if (res.statusCode == 200) {
          offset = 0; // server ignored the range: start over
        } else if (res.statusCode != 206) {
          await res.stream.drain<void>();
          throw HttpException('map_http_${res.statusCode}');
        }
        raf = await part.open(mode: offset > 0 ? FileMode.append : FileMode.write);
        if (offset == 0) await raf.truncate(0);
        var received = offset;
        await for (final chunk in res.stream.timeout(const Duration(seconds: 30))) {
          if (token.cancelled) break;
          await raf.writeFrom(chunk);
          received += chunk.length;
          _set(
            id,
            RegionMapState(phase: MapPhase.downloading, received: received, total: entry.bytes, manifest: entry, installed: _installed[id]),
            force: false,
          );
        }
        await raf.close();
        raf = null;
        if (token.cancelled) {
          _set(id, RegionMapState(phase: MapPhase.paused, received: received, total: entry.bytes, manifest: entry, installed: _installed[id]));
          return;
        }
      }
      await _finish(id, entry, part);
    } on FileSystemException catch (e) {
      await raf?.close();
      raf = null;
      if (_isNoSpace(e)) {
        // Free what we took; the traveller decides what to remove.
        if (await part.exists()) await part.delete();
        _set(id, RegionMapState(phase: MapPhase.failed, failure: MapFailure.storage, total: entry.bytes, manifest: entry, installed: _installed[id]));
      } else {
        _set(id, RegionMapState(phase: MapPhase.failed, failure: MapFailure.storage, total: entry.bytes, manifest: entry, installed: _installed[id]));
      }
    } on HttpException {
      await raf?.close();
      _set(id, RegionMapState(phase: MapPhase.failed, failure: MapFailure.server, total: entry.bytes, manifest: entry, installed: _installed[id]));
    } catch (e) {
      // Network drop, timeout, DNS: keep the partial file to resume.
      await raf?.close();
      final got = await part.exists() ? await part.length() : 0;
      _set(id, RegionMapState(phase: MapPhase.failed, failure: MapFailure.network, received: got, total: entry.bytes, manifest: entry, installed: _installed[id]));
    } finally {
      _active.remove(id);
    }
  }

  static bool _isNoSpace(FileSystemException e) {
    final code = e.osError?.errorCode;
    final msg = '${e.message} ${e.osError?.message}'.toLowerCase();
    return code == 28 || code == 112 || msg.contains('no space') || msg.contains('not enough space') || msg.contains('disk full');
  }

  Future<void> _finish(String id, MapManifestEntry entry, File part) async {
    final length = await part.length();
    var ok = length == entry.bytes;
    if (ok && entry.sha256 != null) {
      final digest = await sha256.bind(part.openRead()).first;
      ok = digest.toString().toLowerCase() == entry.sha256!.toLowerCase();
    }
    if (ok) ok = await _validate(part);
    if (!ok) {
      await part.delete();
      _set(id, RegionMapState(phase: MapPhase.failed, failure: MapFailure.corrupt, total: entry.bytes, manifest: entry, installed: _installed[id]));
      return;
    }
    final target = _finalFile(id);
    if (await target.exists()) await target.delete();
    await part.rename(target.path);
    _installed[id] = InstalledMap(version: entry.version, bytes: length, installedAt: _clock());
    await _saveInstalled();
    _clear(id);
  }

  /// Pauses a running download; the partial file is kept.
  void pause(String id) => _active[id]?.cancelled = true;

  /// Removes a downloaded map and any partial download. Stamps, mission
  /// photos and visits waiting to sync are not touched.
  Future<void> remove(String id) async {
    await ensureLoaded();
    pause(id);
    final f = _finalFile(id);
    if (await f.exists()) await f.delete();
    final dir = await _mapsDir();
    await for (final e in dir.list()) {
      final name = e.uri.pathSegments.last;
      if (e is File && name.startsWith('$id-v') && name.endsWith('.part')) await e.delete();
    }
    _installed.remove(id);
    _transient.remove(id);
    await _saveInstalled();
    notifyListeners();
  }

  Future<void> markOpened(String id) async {
    final m = _installed[id];
    if (m == null) return;
    _installed[id] = m.opened(_clock());
    await _saveInstalled();
  }

  /// Installed maps not opened for a while, oldest first (Figma A2).
  List<MapEntry<String, InstalledMap>> leastRecentlyUsed() {
    final l = _installed.entries.toList()
      ..sort((a, b) => (a.value.lastOpenedAt ?? a.value.installedAt).compareTo(b.value.lastOpenedAt ?? b.value.installedAt));
    return l;
  }

  /// Applies hosted updates for installed maps (when enabled and on Wi-Fi).
  Future<void> autoUpdateIfAllowed({required bool onWifi}) async {
    if (!_autoUpdate || !onWifi || !hosted) return;
    await refreshManifest();
    for (final id in _installed.keys.toList()) {
      if (stateOf(id).phase == MapPhase.updateAvailable) await download(id);
    }
  }

  Future<void> _saveInstalled() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_installedKey, jsonEncode({for (final e in _installed.entries) e.key: e.value.toJson()}));
  }

  @visibleForTesting
  void debugReset() {
    _loaded = false;
    _dir = null;
    _installed.clear();
    _manifest.clear();
    _transient.clear();
    _active.clear();
  }
}
