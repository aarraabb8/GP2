import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_image.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';

import '../models/discover_item.dart';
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

// Favorites store
class DiscoverStore extends ChangeNotifier {
  DiscoverStore._() {
    loadFavorites();
  }

  static final DiscoverStore instance = DiscoverStore._();

  static const String favoritesKey = 'jordanside_favorites';

  final Set<String> favorites = {};

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    final saved = prefs.getStringList(favoritesKey) ?? [];

    favorites
      ..clear()
      ..addAll(saved);

    notifyListeners();
  }

  bool isSaved(String id) {
    return favorites.contains(id);
  }

  Future<void> toggle(String id) async {
    if (favorites.contains(id)) {
      favorites.remove(id);
    } else {
      favorites.add(id);
    }

    notifyListeners();

    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(favoritesKey, favorites.toList());
  }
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
