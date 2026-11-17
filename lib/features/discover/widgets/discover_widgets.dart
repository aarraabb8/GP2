import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/place_data.dart';
import '../../profile/screens/profile_screen.dart';
import '../../trips/screens/my_trips_screen.dart';
import '../screens/explore_screen.dart';
import '../screens/home_screen.dart';
import '../screens/saved_screen.dart';

/// Switches bottom-navigation tabs.
///
/// Home is always the base of the stack; any other tab sits directly on top
/// of it. Tabs therefore never pile up, and back from a tab returns to Home.
void openDiscoverTab(BuildContext context, int index, {required int current}) {
  if (index == current && index != 0) return;
  final navigator = Navigator.of(context);
  PageRoute<void> instant(Widget page) => PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => page,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      );
  navigator.pushAndRemoveUntil(instant(const HomeScreen()), (_) => false);
  final Widget? tab = switch (index) {
    1 => const ExploreScreen(),
    2 => const MyTripsScreen(),
    3 => const SavedScreen(),
    4 => const ProfileScreen(),
    _ => null,
  };
  if (tab != null) navigator.push(instant(tab));
}

const cream = Color(0xFFF8F5EE);
const ink = Color(0xFF292724);
const clay = Color(0xFFB75A3C);
const soft = Color(0xFF8B857B);
const edge = Color(0xFFE6DED1);
const sand = Color(0xFFEDE3D2);

Widget placePhoto(String path, {double? width, double? height}) {
  return Image.asset(
    path,
    width: width,
    height: height,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => Container(
      width: width,
      height: height,
      color: sand,
      child: const Icon(Icons.landscape_outlined, color: clay, size: 34),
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

// Place card
class PlaceTile extends StatelessWidget {
  final PlaceData place;
  final VoidCallback onOpen;

  const PlaceTile({super.key, required this.place, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onOpen,
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: placePhoto(place.image, width: 82, height: 77),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 12,
                        color: soft,
                      ),

                      const SizedBox(width: 2),

                      Expanded(
                        child: Text(
                          place.region,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, color: soft),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 7),

                  Text(
                    '★ ${place.rating} (64)    JOD ${place.price}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            AnimatedBuilder(
              animation: DiscoverStore.instance,
              builder: (context, _) {
                final saved = DiscoverStore.instance.isSaved(place.id);

                return IconButton(
                  onPressed: () {
                    DiscoverStore.instance.toggle(place.id);
                  },
                  icon: Icon(
                    saved ? Icons.favorite : Icons.favorite_border,
                    color: saved ? clay : soft,
                    size: 19,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// Bottom navigation. Tab switching is handled centrally by
// [openDiscoverTab]; [onTap] is kept so existing call sites still compile.
class DiscoverNav extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onTap;

  const DiscoverNav({super.key, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const labels = ['Home', 'Explore', 'Trips', 'Saved', 'Profile'];

    const icons = [
      Icons.home_outlined,
      Icons.explore_outlined,
      Icons.calendar_month_outlined,
      Icons.favorite_border,
      Icons.person_outline,
    ];

    return Container(
      decoration: const BoxDecoration(
        color: cream,
        border: Border(top: BorderSide(color: edge)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(
              5,
              (index) => InkWell(
                onTap: () =>
                    openDiscoverTab(context, index, current: selected),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: selected == index ? sand : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icons[index],
                        color: selected == index ? clay : soft,
                        size: 20,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      labels[index],
                      style: TextStyle(
                        fontSize: 10,
                        color: selected == index ? clay : soft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

