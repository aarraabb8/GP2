import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/backend.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_image.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';

import '../data/discover_store.dart';
import '../models/discover_item.dart';
import '../models/live_destination.dart';
import '../models/place_data.dart';
import 'category_widgets.dart';
import '../../../core/navigation/root_shell.dart';
import '../../profile/screens/profile_screen.dart';
import '../../../core/theme/js_palette.dart';

/// Switches bottom-navigation tabs.
///
/// Inside [RootShell] this just selects the tab (each tab keeps its own
/// stack and scroll position). Outside the shell — older flows and tests
/// that pump a single screen — it opens the shell on that tab.
///
/// Tab order (Figma "Nav/Tab Bar V2"): 0 Home · 1 Explore · 2 Passport ·
/// 3 Trips · 4 Profile.
void openDiscoverTab(BuildContext context, int index, {int? current}) {
  // Legacy order → V4 tabs. Profile is no longer a tab: open it as a page.
  const legacy = [RootTab.home, RootTab.explore, RootTab.passport, RootTab.trips, null];
  final tab = legacy[index.clamp(0, 4)];
  if (tab == null) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
    return;
  }
  final shell = RootShellScope.maybeOf(context);
  if (shell != null) {
    shell.select(tab.index);
    return;
  }
  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
    PageRouteBuilder<void>(
      pageBuilder: (_, __, ___) => RootShell(initialTab: tab),
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    ),
    (_) => false,
  );
}

Color get cream => JsPalette.canvas;
Color get ink => JsPalette.text;
Color get clay => JsPalette.primary;
Color get soft => JsPalette.muted;
Color get edge => JsPalette.border;
Color get sand => JsPalette.surfaceAlt;

Widget placePhoto(String path, {double? width, double? height}) {
  return Image(
    image: jsImageProvider(path),
    width: width,
    height: height,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => Container(
      width: width,
      height: height,
      color: sand,
      child: Icon(Icons.landscape_outlined, color: clay, size: 34),
    ),
  );
}

/// Saved places (hearts), by place id.
///
/// Signed in, they are rows of the server's `wishlist` table. Guests, demo
/// mode and places the server does not have use this device. On sign-in the
/// guest's hearts move to the account; those that can't be sent yet wait on
/// the device under that account's own key, so nobody else sees them.
class DiscoverStore extends ChangeNotifier {
  DiscoverStore._() {
    _catalogue.addListener(_onCatalogue);
    _listenToAuth();
    loadFavorites();
  }

  static final DiscoverStore instance = DiscoverStore._();

  static const String favoritesKey = 'jordanside_favorites';

  /// What the hearts show now.
  final Set<String> favorites = {};

  final _catalogue = DiscoverCatalogStore.instance;
  StreamSubscription<AuthState>? _auth;

  /// Whose hearts these are; null for a guest or the demo.
  String? _owner;
  bool _deviceRead = false, _syncing = false;

  /// Hearts kept on this device only.
  final _local = <String>{};

  /// Hearts known to be on the server: place id → `destinations.id`.
  final _server = <String, String>{};

  /// Taps the server has not answered yet, and the newest tap per place.
  final _wanted = <String, bool>{};
  final _lastTap = <String, int>{};
  int _taps = 0;

  /// Server and device work runs one after the other, so a quick on-off
  /// can't arrive in the wrong order.
  Future<void> _queue = Future.value();

  static String? get _currentUser => Backend.userClient?.auth.currentUser?.id;

  void _listenToAuth() {
    _auth = Backend.publicClient?.auth.onAuthStateChange.listen(
      // Token refreshes keep the same user.
      (_) {
        if (_currentUser != _owner) loadFavorites();
      },
      onError: (Object _) {},
    );
  }

  /// Hearts that waited for the server's places can be sent now.
  void _onCatalogue() {
    final owner = _owner;
    if (owner == null || _syncing || !_catalogue.hasLiveData || _local.isEmpty) return;
    _enqueue(() => _sync(owner));
  }

  Future<T> _enqueue<T>(Future<T> Function() work) {
    final result = _queue.then((_) => work());
    _queue = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> loadFavorites() {
    final owner = _currentUser;
    if (owner != _owner) {
      // Another person, or nobody: the old hearts go at once.
      _owner = owner;
      _deviceRead = false;
      _local.clear();
      _server.clear();
      _wanted.clear();
      _lastTap.clear();
      _show();
    }
    return _enqueue(() async {
      await _readDevice(owner);
      await _sync(owner);
    });
  }

  bool isSaved(String id) => favorites.contains(id);

  /// Adds or removes the heart. The heart changes at once; if the server then
  /// refuses, it changes back and the result is false.
  Future<bool> toggle(String id) async {
    final owner = _currentUser;
    if (owner != _owner) unawaited(loadFavorites());
    final on = !isSaved(id);
    final serverId = owner == null ? null : _serverIdOf(id) ?? _server[id];

    if (serverId == null) {
      on ? _local.add(id) : _local.remove(id);
      _show();
      await _enqueue(() => _writeDevice(owner));
      return true;
    }

    final tap = _lastTap[id] = ++_taps;
    _wanted[id] = on;
    _show();
    return _enqueue(() async {
      if (owner != _owner) return true;
      var ok = true;
      try {
        on ? await _add(owner!, [serverId]) : await _remove(owner!, serverId);
        if (owner != _owner) return true;
        on ? _server[id] = serverId : _server.remove(id);
        if (_local.remove(id)) await _writeDevice(owner);
      } on BackendFailure catch (e) {
        debugPrint('Saved place not sent: $e');
        ok = false;
      }
      if (owner != _owner) return true;
      if (_lastTap[id] == tap) _wanted.remove(id);
      _show();
      return ok;
    });
  }

  String? _serverIdOf(String id) {
    for (final i in _catalogue.items) {
      if (i.id == id) return i is LiveDestination ? i.serverId : null;
    }
    return null;
  }

  void _show() {
    final next = {..._server.keys, ..._local};
    _wanted.forEach((id, on) => on ? next.add(id) : next.remove(id));
    if (setEquals(next, favorites)) return;
    favorites
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  static String _keyOf(String? owner) => owner == null ? favoritesKey : '${favoritesKey}_$owner';

  Future<void> _readDevice(String? owner) async {
    if (_deviceRead || owner != _owner) return;
    final prefs = await SharedPreferences.getInstance();
    if (owner != _owner) return;
    _local.addAll(prefs.getStringList(_keyOf(owner)) ?? const []);
    final guest = owner == null ? const <String>[] : prefs.getStringList(favoritesKey) ?? const <String>[];
    _local.addAll(guest);
    _deviceRead = true;
    _show();
    if (guest.isNotEmpty) {
      await _writeDevice(owner);
      await prefs.remove(favoritesKey);
    }
  }

  Future<void> _writeDevice(String? owner) async {
    if (owner != _owner) return;
    final ids = _local.toList();
    final prefs = await SharedPreferences.getInstance();
    if (ids.isEmpty) {
      await prefs.remove(_keyOf(owner));
    } else {
      await prefs.setStringList(_keyOf(owner), ids);
    }
  }

  /// Reads the account's hearts, then sends the ones waiting on the device.
  Future<void> _sync(String? owner) async {
    if (owner == null || owner != _owner) return;
    _syncing = true;
    try {
      final rows = await Backend.asUser((db) => db.from('wishlist').select('destination_id, destinations(slug)'));
      if (owner != _owner) return;
      _server
        ..clear()
        ..addAll({
          for (final r in rows)
            if (r case {'destination_id': final String serverId, 'destinations': {'slug': final String slug}}) slug: serverId,
        });
      _show();
      if (_local.isEmpty) return;

      await _catalogue.ensureLive();
      if (owner != _owner) return;
      final ready = {
        for (final id in _local)
          if (_serverIdOf(id) case final serverId?) id: serverId,
      };
      if (ready.isEmpty) return;
      await _add(owner, ready.values.toList());
      if (owner != _owner) return;
      _server.addAll(ready);
      _local.removeAll(ready.keys);
      _show();
      await _writeDevice(owner);
    } on BackendFailure catch (e) {
      debugPrint('Saved places not synced: $e'); // they stay on the device
    } finally {
      _syncing = false;
    }
  }

  static Future<void> _add(String owner, List<String> serverIds) => Backend.asUser((db) async {
        try {
          await db.from('wishlist').upsert(
            [for (final id in serverIds) {'tourist_id': owner, 'destination_id': id}],
            onConflict: 'tourist_id,destination_id',
            ignoreDuplicates: true,
          );
        } on PostgrestException catch (e) {
          // For the backend team; the app does not work around it.
          if (e.code == '23503') debugPrint('wishlist 23503: this account may have no row in public.users. ${e.message}');
          rethrow;
        }
      });

  static Future<void> _remove(String owner, String serverId) => Backend.asUser((db) async {
        await db.from('wishlist').delete().eq('tourist_id', owner).eq('destination_id', serverId);
      });

  /// Starts again as after an app start.
  @visibleForTesting
  Future<void> debugRestart() async {
    await _auth?.cancel();
    _owner = null;
    _deviceRead = false;
    _local.clear();
    _server.clear();
    _wanted.clear();
    _lastTap.clear();
    _queue = Future.value();
    _show();
    _listenToAuth();
    await loadFavorites();
  }
}

/// A tap on a heart. Says so when the server did not take it.
Future<void> toggleSaved(BuildContext context, String id) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = context.tr("Couldn't save, try again", 'ما قدرنا نحفظ التغيير، جرّب مرة ثانية');
  if (await DiscoverStore.instance.toggle(id)) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(failed)));
}

// Place card (theme-aware, used by Saved and Results).
class PlaceTile extends StatelessWidget {
  final PlaceData place;
  final VoidCallback onOpen;

  const PlaceTile({super.key, required this.place, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final item = place;
    if (item is DiscoverItem) return DiscoverCard(item: item, onTap: onOpen);
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JsRadius.lg),
          side: BorderSide(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(JsRadius.md),
                  child: placePhoto(place.image, width: 82, height: 77),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      JsLabel(place.name, role: JsText.labelL, maxLines: 1),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined,
                              size: 13, color: c.textSecondary),
                          const SizedBox(width: 2),
                          Expanded(
                            child: JsLabel(place.region,
                                role: JsText.bodyS,
                                color: c.textSecondary,
                                maxLines: 1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.star, size: 14, color: c.accent),
                          const SizedBox(width: 3),
                          JsLabel(place.rating, role: JsText.labelM),
                          const SizedBox(width: 12),
                          JsLabel(jodText(context, place.price), role: JsText.labelL),
                        ],
                      ),
                    ],
                  ),
                ),
                AnimatedBuilder(
                  animation: DiscoverStore.instance,
                  builder: (context, _) {
                    final saved = DiscoverStore.instance.isSaved(place.id);
                    return IconButton(
                      tooltip: saved ? context.tr('Remove from saved', 'إزالة من المحفوظات') : context.tr('Save', 'حفظ'),
                      onPressed: () => DiscoverStore.instance.toggle(place.id),
                      icon: Icon(
                        saved ? Icons.favorite : Icons.favorite_border,
                        color: saved ? c.textBrand : c.textSecondary,
                        size: 20,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Bottom navigation (Figma "Nav/Tab Bar V2", Direction LTR/RTL).
//
// Inside [RootShell] the shell draws the single tab bar, so this returns
// nothing. Pumped on its own, it shows the same [JsTabBar] and switching
// tabs opens the shell. [onTap] is kept so existing call sites compile.
class DiscoverNav extends StatelessWidget {
  final int selected;
  final ValueChanged<int>? onTap;

  const DiscoverNav({super.key, required this.selected, this.onTap});

  @override
  Widget build(BuildContext context) {
    if (RootShellScope.maybeOf(context) != null) return const SizedBox.shrink();
    return JsTabBar(
      selected: selected,
      onTap: (i) => openDiscoverTab(context, i, current: selected),
    );
  }
}
