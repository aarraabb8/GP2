import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/maps/offline/map_blob_store.dart';
import '../../../core/maps/offline/offline_maps.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import 'trip_map_tiles.dart';
import 'trip_route.dart';

enum TripMapPhase { none, waiting, downloading, paused, failed, ready }

enum TripMapFailure { network, storage }

/// A trip map on this device, complete or partly downloaded.
@immutable
class TripMap {
  const TripMap({required this.route, this.phase = TripMapPhase.none, this.done = 0, this.total = 0, this.bytes = 0, this.savedAt, this.failure, this.lessDetail = false});

  final TripRoute route;
  final TripMapPhase phase;

  /// Tiles saved, and wanted.
  final int done, total;
  final int bytes;
  final DateTime? savedAt;
  final TripMapFailure? failure;

  /// The size limit was reached: the far ends of the road have less detail.
  final bool lessDetail;

  bool get isReady => phase == TripMapPhase.ready;

  /// A complete map is on the device, even while a newer one is coming.
  bool get isUsable => savedAt != null;
  bool get isBusy => phase == TripMapPhase.downloading || phase == TripMapPhase.waiting;
  double get progress => total == 0 ? 0 : (done / total).clamp(0, 1);

  TripMap _with({TripMapPhase? phase, int? done, int? total, int? bytes, DateTime? savedAt, TripMapFailure? failure, bool? lessDetail}) => TripMap(
        route: route,
        phase: phase ?? this.phase,
        done: done ?? this.done,
        total: total ?? this.total,
        bytes: bytes ?? this.bytes,
        savedAt: savedAt ?? this.savedAt,
        failure: failure,
        lessDetail: lessDetail ?? this.lessDetail,
      );

  Map<String, Object?> toJson() => {
        'route': route.toJson(),
        'ready': isReady,
        'done': done,
        'total': total,
        'bytes': bytes,
        'savedAt': savedAt?.toIso8601String(),
        'lessDetail': lessDetail,
      };

  factory TripMap.fromJson(Map<String, Object?> j) => TripMap(
        route: TripRoute.fromJson((j['route']! as Map).cast()),
        phase: j['ready'] == true ? TripMapPhase.ready : TripMapPhase.paused,
        done: j['done']! as int,
        total: j['total']! as int,
        bytes: j['bytes']! as int,
        savedAt: DateTime.tryParse(j['savedAt'] as String? ?? ''),
        lessDetail: j['lessDetail'] == true,
      );
}

class _Stopped implements Exception {
  const _Stopped();
}

/// Downloads trip maps and remembers them. The files themselves are in
/// [OfflineMaps]; what is on each map stays here, so a trip opens with no
/// internet even when the booking cannot be read.
class TripMapStore extends ChangeNotifier {
  TripMapStore({http.Client? client, this.retryWait = const Duration(seconds: 1)}) : _client = client ?? http.Client();
  static TripMapStore instance = TripMapStore();

  static const _key = 'trip_maps_v1';
  static const _townsKey = 'trip_map_towns_v1';

  final http.Client _client;
  final Duration retryWait;
  final _maps = <String, TripMap>{};
  final _towns = <String, List<JordanTown>>{};
  final _stop = <String>{};
  Future<void>? _loading;
  Future<void> _queue = Future.value();

  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      for (final j in jsonDecode(prefs.getString(_key) ?? '[]') as List) {
        final m = TripMap.fromJson((j as Map).cast());
        _maps[m.route.id] = m;
      }
      (jsonDecode(prefs.getString(_townsKey) ?? '{}') as Map).forEach((id, names) {
        _towns[id as String] = [for (final n in names as List) JordanTown.values.byName(n as String)];
      });
    } on Object {
      // Damaged notes: the maps can be downloaded again.
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode([for (final m in _maps.values) m.toJson()]));
  }

  /// The newest first.
  List<TripMap> get all => _maps.values.toList().reversed.toList();
  int get bytes => _maps.values.fold(0, (s, m) => s + m.bytes);
  TripMap? of(String id) => _maps[id];

  /// The towns the traveller chose for a trip, or null.
  List<JordanTown>? townsOf(String id) => _towns[id];

  Future<void> setTowns(String id, List<JordanTown> towns) async {
    _towns[id] = List.of(towns);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_townsKey, jsonEncode(_towns.map((k, v) => MapEntry(k, [for (final t in v) t.name]))));
  }

  static String bucketOf(String id) => id.replaceAll(RegExp('[^A-Za-z0-9-]'), '_');

  void _set(TripMap m) {
    _maps[m.route.id] = m;
    notifyListeners();
  }

  /// Downloads [route], or carries on where it stopped. One map at a time, to
  /// stay within the four requests the map provider allows.
  Future<void> download(TripRoute route) async {
    await ensureLoaded();
    final id = route.id;
    if (_maps[id]?.isBusy ?? false) return;
    _stop.remove(id);
    final before = _maps.remove(id); // so that it comes back as the newest
    final same = before?.route.signature == route.signature;
    _set(TripMap(
      route: route,
      phase: _maps.values.any((m) => m.isBusy) ? TripMapPhase.waiting : TripMapPhase.downloading,
      done: same ? before!.done : 0,
      total: same ? before!.total : 0,
      bytes: before?.bytes ?? 0,
      savedAt: before?.savedAt,
    ));
    final turn = _queue.then((_) => _run(route));
    _queue = turn;
    await turn;
  }

  Future<void> _run(TripRoute route) async {
    final id = route.id, bucket = bucketOf(id);
    TripMap now() => _maps[id]!;
    try {
      _check(id);
      final tiles = tilesForRoute(route);
      final have = await OfflineMaps.blobs.keys(bucket);
      final todo = [for (final t in tiles) if (!have.contains(t.key)) t];
      var bytes = have.isEmpty ? 0 : now().bytes;
      var done = tiles.length - todo.length;
      _set(now()._with(phase: TripMapPhase.downloading, done: done, total: tiles.length, bytes: bytes));
      await _save();
      final style = await OfflineMaps.saveStyle((url) async {
        _check(id);
        return await _get(url) ?? (throw const TripMapUnavailable());
      });
      if (have.isEmpty) bytes += style.bytes;
      var received = style.bytes;
      var next = 0;
      var full = false;
      Object? failed;
      Future<void> worker() async {
        while (next < todo.length && !full && failed == null) {
          final t = todo[next++];
          try {
            _check(id);
            final url = style.tiles[t.source]!.replaceFirst('{z}', '${t.z}').replaceFirst('{x}', '${t.x}').replaceFirst('{y}', '${t.y}');
            final b = await _get(url) ?? Uint8List(0); // empty: nothing there
            await OfflineMaps.blobs.write(bucket, t.key, b);
            bytes += b.length;
            received += b.length;
            done++;
            if (received > OfflineMaps.maxBytes - 2 * 1024 * 1024) full = true;
            if (_maps.containsKey(id)) _set(now()._with(done: done, bytes: bytes));
          } on Object catch (e) {
            failed ??= e;
          }
        }
      }

      await Future.wait([for (var i = 0; i < OfflineMaps.parallel; i++) worker()]);
      if (failed != null) throw failed!;
      _set(now()._with(phase: TripMapPhase.ready, savedAt: DateTime.now(), lessDetail: (full && next < todo.length) || tiles.length >= OfflineMaps.maxTiles - 50));
      await OfflineMaps.addPack(bucket);
    } on _Stopped {
      if (_maps.containsKey(id)) _set(now()._with(phase: TripMapPhase.paused));
    } on MapStorageFull {
      _set(now()._with(phase: TripMapPhase.failed, failure: TripMapFailure.storage));
    } on Object catch (e) {
      debugPrint('Trip map not downloaded: $e');
      if (_maps.containsKey(id)) _set(now()._with(phase: TripMapPhase.failed, failure: TripMapFailure.network));
    }
    await _save();
  }

  void _check(String id) {
    if (_stop.contains(id)) throw const _Stopped();
  }

  /// The file at [url], or null when the server has none there.
  Future<Uint8List?> _get(String url) async {
    for (var attempt = 0;; attempt++) {
      try {
        final r = await _client.get(Uri.parse(url), headers: OfflineMaps.headers).timeout(const Duration(seconds: 25));
        if (r.statusCode == 200) return r.bodyBytes;
        if (r.statusCode == 204 || r.statusCode == 404) return null;
        throw http.ClientException('HTTP ${r.statusCode}');
      } on Exception {
        if (attempt == 2) rethrow;
        await Future<void>.delayed(retryWait * (attempt + 1));
      }
    }
  }

  /// Stops after the files that are on their way now.
  void pause(String id) {
    if (_stop.add(id)) notifyListeners();
  }

  bool isStopping(String id) => _stop.contains(id) && (_maps[id]?.isBusy ?? false);

  Future<void> remove(String id) async {
    _stop.add(id);
    if (_maps[id]?.isBusy ?? false) await _queue;
    _maps.remove(id);
    notifyListeners();
    final bucket = bucketOf(id);
    await OfflineMaps.removePack(bucket);
    await OfflineMaps.blobs.deleteBucket(bucket);
    await _save();
  }
}

/// The map server has no style file at its usual address.
class TripMapUnavailable implements Exception {
  const TripMapUnavailable();
}
