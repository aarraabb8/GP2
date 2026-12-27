import 'dart:typed_data';

/// Cuts the part of a vector tile that covers a deeper tile, so an area whose
/// detailed tile was not downloaded shows the roads of the wider one instead
/// of nothing.
///
/// [levels] is how many zooms deeper the wanted tile is; [dx] and [dy] are its
/// place inside the [tile], counted in tiles of the deeper zoom. The tile is an
/// uncompressed Mapbox Vector Tile.
Uint8List overzoomTile(Uint8List tile, int levels, int dx, int dy) {
  final out = BytesBuilder();
  final r = _Reader(tile);
  while (r.more) {
    final tag = r.varint();
    if (tag == 26) {
      _field(out, 26, _layer(r.bytes(), levels, dx, dy));
    } else {
      r.skip(tag);
    }
  }
  return out.toBytes();
}

Uint8List _layer(Uint8List layer, int levels, int dx, int dy) {
  var extent = 4096;
  for (final r = _Reader(layer); r.more;) {
    final tag = r.varint();
    tag == 40 ? extent = r.varint() : r.skip(tag);
  }
  final out = BytesBuilder();
  final r = _Reader(layer);
  while (r.more) {
    final start = r.at;
    final tag = r.varint();
    if (tag == 18) {
      final feature = _feature(r.bytes(), 1 << levels, dx * extent, dy * extent, extent);
      if (feature != null) _field(out, 18, feature);
    } else {
      r.skip(tag);
      out.add(Uint8List.sublistView(layer, start, r.at));
    }
  }
  return out.toBytes();
}

/// The feature with its geometry moved and scaled, or null when it is all
/// outside the wanted tile.
Uint8List? _feature(Uint8List feature, int scale, int ox, int oy, int extent) {
  final out = BytesBuilder();
  final r = _Reader(feature);
  while (r.more) {
    final start = r.at;
    final tag = r.varint();
    if (tag != 34) {
      r.skip(tag);
      out.add(Uint8List.sublistView(feature, start, r.at));
      continue;
    }
    final g = _Reader(r.bytes());
    final moved = BytesBuilder();
    var first = true;
    var x = 0, y = 0;
    const far = 1000000000000;
    var minX = far, minY = far, maxX = -far, maxY = -far;
    while (g.more) {
      final command = g.varint();
      _varint(moved, command);
      if (command & 7 == 7) continue; // close path
      for (var i = command >> 3; i > 0; i--) {
        var mx = _unzig(g.varint()) * scale, my = _unzig(g.varint()) * scale;
        if (first) {
          // Every later point is relative to the one before it.
          mx -= ox;
          my -= oy;
          first = false;
        }
        x += mx;
        y += my;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
        _varint(moved, _zig(mx));
        _varint(moved, _zig(my));
      }
    }
    if (maxX < 0 || maxY < 0 || minX > extent || minY > extent) return null;
    _field(out, 34, moved.toBytes());
  }
  return out.toBytes();
}

// Without shifts of negative numbers: the web build has 32-bit ones.
int _zig(int v) => v < 0 ? -v * 2 - 1 : v * 2;
int _unzig(int v) => v.isOdd ? -((v + 1) ~/ 2) : v ~/ 2;

void _varint(BytesBuilder out, int v) {
  while (v > 127) {
    out.addByte(v % 128 + 128);
    v = v ~/ 128;
  }
  out.addByte(v);
}

void _field(BytesBuilder out, int tag, Uint8List bytes) {
  _varint(out, tag);
  _varint(out, bytes.length);
  out.add(bytes);
}

class _Reader {
  _Reader(this.b);
  final Uint8List b;
  int at = 0;
  bool get more => at < b.length;

  int varint() {
    var v = 0, m = 1;
    while (true) {
      final c = b[at++];
      v += (c % 128) * m;
      if (c < 128) return v;
      m *= 128;
    }
  }

  Uint8List bytes() {
    final n = varint();
    at += n;
    return Uint8List.sublistView(b, at - n, at);
  }

  void skip(int tag) => switch (tag & 7) { 0 => varint(), 1 => at += 8, 2 => bytes(), 5 => at += 4, _ => throw const FormatException('not a vector tile') };
}
