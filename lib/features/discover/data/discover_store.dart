import 'package:flutter/foundation.dart';

import '../models/discover_item.dart';
import 'demo_discover_catalog.dart';

/// Where Explore records come from. Today that is the bundled demo set; a
/// Supabase implementation can replace it here without touching any screen.
abstract interface class DiscoverSource {
  Future<List<DiscoverItem>> load();
}

class DemoDiscoverSource implements DiscoverSource {
  const DemoDiscoverSource();
  @override
  Future<List<DiscoverItem>> load() async => demoDiscoverItems;
}

/// Loads the records once and keeps them. Changing category or search only
/// filters [items] in memory, so it never causes another request.
class DiscoverCatalogStore extends ChangeNotifier {
  DiscoverCatalogStore._();
  static final DiscoverCatalogStore instance = DiscoverCatalogStore._();

  @visibleForTesting
  static DiscoverSource? debugSource;

  List<DiscoverItem> _items = const [];
  Future<void>? _loading;
  bool _loaded = false, _failed = false;

  List<DiscoverItem> get items => _items;
  bool get isLoaded => _loaded;
  bool get hasFailed => _failed;

  Future<void> ensureLoaded() => _loaded ? Future<void>.value() : (_loading ??= _load());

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

  @visibleForTesting
  void debugReset() {
    _items = const [];
    _loaded = _failed = false;
    _loading = null;
  }
}
