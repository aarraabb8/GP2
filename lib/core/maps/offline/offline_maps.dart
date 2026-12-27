import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../map_config.dart';
import 'map_blob_store.dart';
import 'tile_overzoom.dart';

/// One map tile. [source] is the name the map style gives its source.
@immutable
class MapTile {
  const MapTile(this.source, this.z, this.x, this.y);

  /// Roads, places and names (vector).
  static const base = 'openmaptiles';

  /// The painted relief of the far zooms (images).
  static const relief = 'ne2_shaded';

  final String source;
  final int z, x, y;
  String get key => '${source}_${z}_${x}_$y';

  @override
  bool operator ==(Object other) => other is MapTile && other.key == key;
  @override
  int get hashCode => Object.hash(source, z, x, y);
}

/// The maps saved on this device, for the whole app: which ones are complete,
/// and how the map layer reads them with no network.
///
/// The map is OpenFreeMap's. Its terms (https://openfreemap.org/tos/, 19 Dec
/// 2026) let a user download up to [maxTiles] tiles or [maxBytes] at a time, with
/// at most [parallel] requests at once and a User-Agent that names the app.
abstract final class OfflineMaps {
  static const maxTiles = 3000;
  static const maxBytes = 50 * 1024 * 1024;
  static const parallel = 4;
  static const _packsKey = 'offline_map_packs';
  static const _styleBucket = 'style';

  static MapBlobStore blobs = MapBlobStore.device();
  static List<String>? _packs;

  /// Goes up with every change, so the map does not reuse tiles it remembers.
  static final ValueNotifier<int> revision = ValueNotifier(0);

  /// Browsers do not let a page set it; they name the site themselves.
  static const Map<String, String> headers = kIsWeb ? {} : {'User-Agent': 'JordanSide/1.0 (com.jordanside.app)'};

  /// Buckets of the complete maps, newest first.
  static Future<List<String>> packs() async {
    try {
      return _packs ??= (await SharedPreferences.getInstance()).getStringList(_packsKey) ?? const [];
    } on Object {
      return const []; // no storage here: the map works online only
    }
  }

  static Future<void> addPack(String bucket) async => _setPacks([bucket, ...(await packs()).where((p) => p != bucket)]);
  static Future<void> removePack(String bucket) async => _setPacks([...(await packs()).where((p) => p != bucket)]);

  static Future<void> _setPacks(List<String> list) async {
    _packs = List.unmodifiable(list);
    revision.value++;
    await (await SharedPreferences.getInstance()).setStringList(_packsKey, list);
  }

  @visibleForTesting
  static void reset() => _packs = null;

  static String _styleKey(String url) => sha1.convert(utf8.encode(url)).toString();

  /// Reads a style file that was saved before. Used as the network of the style reader.
  static http.Client savedStyle() => _SavedStyleClient();

  /// Saves both map styles (light and dark) with everything they need, and
  /// returns the address of the vector tiles, relief tiles and the bytes used.
  static Future<({Map<String, String> tiles, int bytes})> saveStyle(Future<Uint8List> Function(String url) get) async {
    var bytes = 0;
    Future<Uint8List> keep(String url) async {
      final b = await get(url);
      bytes += b.length;
      await blobs.write(_styleBucket, _styleKey(url), b);
      return b;
    }

    Future<Map<String, Object?>> json(String url) async => (jsonDecode(utf8.decode(await keep(url))) as Map).cast();

    final tiles = <String, String>{};
    final wanted = <String>{};
    for (final style in [MapStyle.streets, MapStyle.streetsDark]) {
      final s = await json(MapConfig.openMapStyleUrl(style));
      for (final MapEntry(:key, :value) in (s['sources']! as Map).entries) {
        if (tiles.containsKey(key)) continue;
        final source = value as Map;
        final list = (source['tiles'] ?? (await json(source['url'] as String))['tiles']) as List;
        tiles[key as String] = list.first as String;
      }
      final sprite = s['sprite'] as String;
      wanted.addAll(['$sprite@2x.json', '$sprite@2x.png']);
      final fonts = {
        for (final l in s['layers']! as List)
          if ((l as Map)['layout'] case {'text-font': final List<Object?> f}) f.join(','),
      };
      for (final f in fonts) {
        // Latin letters and punctuation. Arabic is drawn with the phone's font.
        for (final start in const [0, 256, 8192]) {
          wanted.add(GlyphSource.glyphRangeUrl(s['glyphs']! as String, f, start));
        }
      }
    }
    for (final url in wanted) {
      await keep(url);
    }
    return (tiles: tiles, bytes: bytes);
  }

  static Future<Uint8List?> readStyle(String url) => blobs.read(_styleBucket, _styleKey(url));
}

class _SavedStyleClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final b = await OfflineMaps.readStyle('${request.url}') ?? await OfflineMaps.readStyle(Uri.decodeFull('${request.url}'));
    return http.StreamedResponse(Stream.value(b ?? const []), b == null ? 404 : 200);
  }
}

/// Tiles of one source from the saved maps, never from the network. A detailed
/// tile that was not saved is cut out of the closest wider one.
class SavedTileProvider extends VectorTileProvider {
  SavedTileProvider(this.source) : _revision = OfflineMaps.revision.value;

  final String source;
  final int _revision;

  @override
  int get maximumZoom => source == MapTile.relief ? 6 : 14;
  @override
  int get minimumZoom => 0;
  @override
  String get cacheKey => 'saved-$_revision-$source';
  @override
  bool get cacheBytesToDisk => false;

  Future<Uint8List?> _read(int z, int x, int y) async {
    final key = MapTile(source, z, x, y).key;
    for (final p in await OfflineMaps.packs()) {
      final b = await OfflineMaps.blobs.read(p, key);
      if (b != null) return b;
    }
    return null;
  }

  @override
  Future<TileResponse> load(TileKey tile, {CancellationToken? cancellation}) async {
    for (var up = 0; up <= tile.z; up++) {
      if (cancellation?.isCancelled ?? false) return const TileResponseCancelled();
      final b = await _read(tile.z - up, tile.x >> up, tile.y >> up);
      if (b == null) {
        if (source == MapTile.relief) break; // an image cannot be cut this way
        continue;
      }
      if (b.isEmpty) break; // the map has nothing there
      if (up == 0) return TileResponseData(b);
      try {
        final cut = overzoomTile(b, up, tile.x - ((tile.x >> up) << up), tile.y - ((tile.y >> up) << up));
        return cut.isEmpty ? const TileResponseNotFound() : TileResponseData(cut);
      } on Object {
        break; // a damaged file: an empty tile is better than no map
      }
    }
    return const TileResponseNotFound();
  }
}
