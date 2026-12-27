import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'map_blob_store.dart';

MapBlobStore createMapBlobStore() => _CacheMapBlobStore();

/// Cache Storage needs a secure page: https, or localhost.
class _CacheMapBlobStore implements MapBlobStore {
  final _open = <String, Future<web.Cache>>{};

  String _name(String bucket) => 'jordanside-map-$bucket';
  // Never requested: Cache Storage only takes web addresses as keys.
  String _url(String key) => 'https://offline-map.invalid/$key';
  Future<web.Cache> _bucket(String b) => _open[b] ??= web.window.caches.open(_name(b)).toDart;

  @override
  Future<void> write(String bucket, String key, Uint8List bytes) async {
    try {
      final cache = await _bucket(bucket);
      await cache.put(_url(key).toJS, web.Response(bytes.toJS)).toDart;
    } on Object {
      throw const MapStorageFull();
    }
  }

  @override
  Future<Uint8List?> read(String bucket, String key) async {
    try {
      final found = await (await _bucket(bucket)).match(_url(key).toJS).toDart;
      return found == null ? null : (await found.arrayBuffer().toDart).toDart.asUint8List();
    } on Object {
      return null;
    }
  }

  @override
  Future<Set<String>> keys(String bucket) async {
    try {
      final all = (await (await _bucket(bucket)).keys().toDart).toDart;
      return {for (final r in all) Uri.parse(r.url).pathSegments.last};
    } on Object {
      return {};
    }
  }

  @override
  Future<void> deleteBucket(String bucket) async {
    _open.remove(bucket);
    await web.window.caches.delete(_name(bucket)).toDart;
  }
}
