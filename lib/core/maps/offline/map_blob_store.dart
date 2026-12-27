import 'dart:typed_data';

import 'map_blob_store_io.dart' if (dart.library.js_interop) 'map_blob_store_web.dart';

/// The device has no room left for a map file.
class MapStorageFull implements Exception {
  const MapStorageFull();
}

/// Small files kept on this device, grouped in buckets: one bucket for each
/// downloaded map and one for the map style. Files on a phone or computer, the
/// browser's Cache Storage on the web.
abstract interface class MapBlobStore {
  factory MapBlobStore.device() => createMapBlobStore();

  /// Throws [MapStorageFull] when there is no room.
  Future<void> write(String bucket, String key, Uint8List bytes);
  Future<Uint8List?> read(String bucket, String key);
  Future<Set<String>> keys(String bucket);
  Future<void> deleteBucket(String bucket);
}
