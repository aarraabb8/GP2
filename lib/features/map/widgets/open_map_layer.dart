import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart' hide Theme;
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart';
import 'package:http/http.dart' as http;

import '../../../core/maps/offline/offline_maps.dart';

/// The OpenFreeMap base map, drawn from vector tiles with labels in the
/// app's language. Needs no key.
///
/// With [savedOnly], or when there is no internet and the traveller has
/// downloaded a map, it is drawn from the files on the device alone.
class OpenMapLayer extends StatefulWidget {
  const OpenMapLayer({super.key, required this.styleUrl, required this.language, required this.onFailed, this.savedOnly = false});

  final String styleUrl;

  /// `ar` or `en`. Places without a name in it keep their local name.
  final String language;

  /// Called once when the style can't be loaded, for example with no network.
  final VoidCallback onFailed;

  /// Never asks the network.
  final bool savedOnly;

  @override
  State<OpenMapLayer> createState() => _OpenMapLayerState();
}

class _OpenMapLayerState extends State<OpenMapLayer> {
  /// Loaded styles are shared by every map and kept while the app runs.
  /// There are at most four online: light and dark, in two languages.
  static final Map<String, Future<Style>> _styles = {};

  Style? _style;
  Timer? _giveUp;
  StreamSubscription<Object?>? _network;

  /// Whether the map shown now comes from the device.
  bool? _saved;

  String get _id => '${widget.styleUrl}|${widget.language}${_saved ?? false ? '|${OfflineMaps.revision.value}' : ''}';

  @override
  void initState() {
    super.initState();
    _giveUp = Timer(const Duration(seconds: 20), () => _fail('no answer in 20 seconds'));
    OfflineMaps.revision.addListener(_load);
    unawaited(_load());
  }

  /// Without a downloaded map there is nothing to choose.
  Future<bool> _useSaved() async {
    if (widget.savedOnly) return true;
    if ((await OfflineMaps.packs()).isEmpty) return false;
    // The connection may come and go while the map is open.
    if (mounted) _network ??= Connectivity().onConnectivityChanged.listen((_) => _load(), onError: (_) {});
    try {
      await http.head(Uri.parse(widget.styleUrl)).timeout(const Duration(seconds: 4));
      return false;
    } on Object {
      return true;
    }
  }

  @override
  void dispose() {
    _giveUp?.cancel();
    _network?.cancel();
    OfflineMaps.revision.removeListener(_load);
    super.dispose();
  }

  void _fail(Object reason) {
    _giveUp?.cancel();
    _styles.remove(_id); // so that "Try again" really tries again
    debugPrint('Map style not loaded: $reason');
    if (mounted) widget.onFailed();
  }

  Future<void> _load() async {
    try {
      final saved = await _useSaved();
      if (!mounted || (_style != null && saved == _saved && !saved)) return;
      _saved = saved;
      final style = await (_styles[_id] ??= saved
          ? StyleReader(
              uri: widget.styleUrl,
              language: widget.language,
              cache: false,
              httpClient: OfflineMaps.savedStyle(),
              resolveProvider: (source) async => SavedTileProvider(source),
            ).read()
          : StyleReader(uri: widget.styleUrl, language: widget.language).read());
      _giveUp?.cancel();
      if (mounted) setState(() => _style = style);
    } on Object catch (e) {
      _fail(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _style;
    if (s == null) return const SizedBox.shrink();
    return VectorTileLayer(
      key: ObjectKey(s),
      theme: s.theme,
      tileProviders: s.providers,
      rasterSources: s.rasterSources,
      sprites: s.sprites,
      glyphs: s.glyphs,
    );
  }
}
