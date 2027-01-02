import 'package:flutter/foundation.dart';

import '../../../core/data/backend.dart';
import '../models/discover_item.dart';
import '../models/live_destination.dart';
import 'demo_discover_catalog.dart';

/// Where the bundled Explore records come from.
abstract interface class DiscoverSource {
  Future<List<DiscoverItem>> load();
}

class DemoDiscoverSource implements DiscoverSource {
  const DemoDiscoverSource();
  @override
  Future<List<DiscoverItem>> load() async => demoDiscoverItems;
}

/// Real places on the JordanSide server. Everyone may read them.
abstract interface class DestinationSource {
  /// Rows of `destinations`, or a thrown [BackendFailure].
  Future<List<Map<String, Object?>>> load();
}

class SupabaseDestinationSource implements DestinationSource {
  const SupabaseDestinationSource();
  @override
  Future<List<Map<String, Object?>>> load() => Backend.read((db) => db
      .from('destinations')
      .select('*, destination_photos(*), destination_activities(*)')
      .eq('status', 'approved')
      .not('slug', 'is', null)
      .order('title', ascending: true));
}

/// Shows the bundled records at once, then replaces them with the real places
/// from the server. Without an answer from the server the bundled records
/// stay. Changing category or search only filters [items]
/// in memory, so it never causes another request.
class DiscoverCatalogStore extends ChangeNotifier {
  DiscoverCatalogStore._();
  static final DiscoverCatalogStore instance = DiscoverCatalogStore._();

  @visibleForTesting
  static DiscoverSource? debugSource;
  @visibleForTesting
  static DestinationSource? debugDestinations;

  List<DiscoverItem> _items = const [];
  Future<void>? _loading, _loadingLive;
  bool _loaded = false, _failed = false, _live = false;

  List<DiscoverItem> get items => _items;
  bool get isLoaded => _loaded;
  bool get hasFailed => _failed;

  /// True once the server's places are in [items].
  bool get hasLiveData => _live;

  Future<void> ensureLoaded() async {
    if (!_loaded) await (_loading ??= _load());
    // A failed server read is tried again the next time a page opens.
    if (_loaded && !_live) _loadingLive ??= _loadLive().whenComplete(() => _loadingLive = null);
  }

  /// Like [ensureLoaded], and also waits for the server's answer. Check
  /// [hasLiveData] after it: the server may not have answered.
  Future<void> ensureLive() async {
    await ensureLoaded();
    await _loadingLive;
  }

  Future<void> _load() async {
    try {
      _items = List.unmodifiable(await (debugSource ?? const DemoDiscoverSource()).load());
      _loaded = true;
      _failed = false;
    } catch (_) {
      _failed = true;
    }
    _loading = null;
    notifyListeners();
  }

  Future<void> _loadLive() async {
    final source = debugDestinations ?? (debugSource == null && Backend.publicClient != null ? const SupabaseDestinationSource() : null);
    if (source != null) {
      try {
        final rows = await source.load();
        _items = List.unmodifiable(mergeDestinations(_items, rows));
        _live = true;
        notifyListeners();
      } on Object catch (e) {
        debugPrint('Destinations not loaded: $e');
      }
    }
  }

  @visibleForTesting
  void debugReset() {
    _items = const [];
    _loaded = _failed = _live = false;
    _loading = _loadingLive = null;
  }
}
