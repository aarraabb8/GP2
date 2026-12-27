import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'map_blob_store.dart';

MapBlobStore createMapBlobStore() => FileMapBlobStore(() async => Directory('${(await getApplicationSupportDirectory()).path}/trip_maps'));

class FileMapBlobStore implements MapBlobStore {
  FileMapBlobStore(this._root);
  final Future<Directory> Function() _root;
  late final Future<Directory> _dir = _root();
  final _made = <String>{};
  int _temp = 0;

  Future<Directory> _bucket(String name) async => Directory('${(await _dir).path}/$name');

  @override
  Future<void> write(String bucket, String key, Uint8List bytes) async {
    try {
      final dir = await _bucket(bucket);
      if (!_made.contains(bucket)) {
        await dir.create(recursive: true);
        _made.add(bucket);
      }
      // Written aside and renamed, so a stopped app never leaves half a file.
      final temp = File('${dir.path}/.part${_temp++}');
      await temp.writeAsBytes(bytes, flush: false);
      await temp.rename('${dir.path}/$key');
    } on FileSystemException {
      throw const MapStorageFull();
    }
  }

  @override
  Future<Uint8List?> read(String bucket, String key) async {
    try {
      return await File('${(await _bucket(bucket)).path}/$key').readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<Set<String>> keys(String bucket) async {
    final dir = await _bucket(bucket);
    if (!await dir.exists()) return {};
    return {
      await for (final f in dir.list())
        if (!f.uri.pathSegments.last.startsWith('.part')) f.uri.pathSegments.last,
    };
  }

  @override
  Future<void> deleteBucket(String bucket) async {
    _made.remove(bucket);
    final dir = await _bucket(bucket);
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
