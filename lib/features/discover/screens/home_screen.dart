import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';
import 'search_screen.dart';
import 'explore_screen.dart';
import 'saved_screen.dart';
import 'place_details_screen.dart';
import '../../authentication/screens/onboarding_storage.dart';
import '../../../core/demo/demo_mode.dart';
import '../../notifications/screens/notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String category = 'All';

  List<String> selectedInterests = [];
  bool loadingInterests = true;

  @override
  void initState() {
    super.initState();
    loadInterests();
  }

  Future<void> loadInterests() async {
    // Real Supabase user, or the local demo id while demo mode is active.
    final userId = DemoMode.onboardingUserId();

    if (userId == null) {
      if (!mounted) return;

      setState(() {
        selectedInterests = [];
        loadingInterests = false;
      });
      return;
    }

    try {
      final interests = await OnboardingStorage.getInterests(userId);

      if (!mounted) return;

      setState(() {
        selectedInterests = interests;
        loadingInterests = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        selectedInterests = [];
        loadingInterests = false;
      });
    }
  }

  String getUserName() {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      return 'Explorer';
    }

    final metadata = user.userMetadata ?? {};

    final rawName =
        metadata['full_name'] ?? metadata['name'] ?? metadata['username'];

    final name = rawName?.toString().trim() ?? '';

    if (name.isNotEmpty) {
      return name.split(RegExp(r'\s+')).first;
    }

    final email = user.email?.trim() ?? '';

    if (email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'Explorer';
  }

  void open(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  void nav(int i) {
    if (i == 1) {
      open(const ExploreScreen());
    } else if (i == 3) {
      open(const SavedScreen());
    } else if (i != 0) {
      openDiscoverTab(context, i, current: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = demoPlaces
        .where((p) => category == 'All' || p.category == category)
        .toList();

    final hero = filtered.isEmpty ? null : filtered.first;

    final forYouPlaces = recommendedPlaces(selectedInterests);

    return Scaffold(
      backgroundColor: cream,
      bottomNavigationBar: DiscoverNav(selected: 0, onTap: nav),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
          children: [
            // Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Marhaba, ${getUserName()} 👋',
                        style: const TextStyle(color: soft, fontSize: 11),
                      ),

                      const SizedBox(height: 4),

                      const Text(
                        'Explore Jordan',
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          color: ink,
                          fontWeight: FontWeight.bold,
                          fontSize: 30,
                        ),
                      ),
                    ],
                  ),
                ),

                IconButton(
                  onPressed: () {
                    open(const NotificationsScreen());
                  },
                  icon: const Icon(
                    Icons.notifications_none_outlined,
                    color: ink,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 19),

            // Search bar
            InkWell(
              onTap: () => open(const SearchScreen()),
              child: Container(
                height: 45,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: edge),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search, size: 18, color: soft),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Where to next?',
                        style: TextStyle(color: soft, fontSize: 12),
                      ),
                    ),
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: sand,
                      child: Icon(Icons.tune, size: 16, color: soft),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 13),

            // Categories
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: ['All', 'Hiking', 'Camping', 'Culture', 'Nature'].map(
                  (c) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: category == c,
                        onSelected: (_) {
                          setState(() {
                            category = c;
                          });
                        },
                        showCheckmark: false,
                        selectedColor: ink,
                        backgroundColor: Colors.white,
                        side: BorderSide(color: category == c ? ink : edge),
                        labelStyle: TextStyle(
                          fontSize: 11,
                          color: category == c ? Colors.white : ink,
                        ),
                      ),
                    );
                  },
                ).toList(),
              ),
            ),

            const SizedBox(height: 17),

            // Hidden gems section
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Hidden gems',
                    style: TextStyle(
                      color: ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => open(const ExploreScreen()),
                  child: const Text(
                    'See all',
                    style: TextStyle(color: clay, fontSize: 11),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 4),

            if (hero != null)
              InkWell(
                onTap: () => open(PlaceDetailsScreen(place: hero)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: SizedBox(
                    height: 260,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        placePhoto(hero.image),

                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Color(0xCC1B1715)],
                            ),
                          ),
                        ),

                        // Favorite button
                        Positioned(
                          top: 12,
                          right: 12,
                          child: AnimatedBuilder(
                            animation: DiscoverStore.instance,
                            builder: (_, __) {
                              return CircleAvatar(
                                radius: 17,
                                backgroundColor: Colors.white,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  onPressed: () {
                                    DiscoverStore.instance.toggle(hero.id);
                                  },
                                  icon: Icon(
                                    DiscoverStore.instance.isSaved(hero.id)
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: clay,
                                    size: 19,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                        // Place information
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 14,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Hidden gem',
                                  style: TextStyle(fontSize: 10, color: ink),
                                ),
                              ),

                              const SizedBox(height: 8),

                              Text(
                                hero.name,
                                style: const TextStyle(
                                  fontFamily: 'Georgia',
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),

                              const SizedBox(height: 4),

                              Text(
                                '⌖ ${hero.region}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),

                              const SizedBox(height: 8),

                              Row(
                                children: [
                                  Text(
                                    '★ ${hero.rating}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const Spacer(),
                                  const Text(
                                    'From  ',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10,
                                    ),
                                  ),
                                  Text(
                                    'JOD ${hero.price}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            if (hero == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No places in this category yet',
                  style: TextStyle(color: soft),
                ),
              ),

            const SizedBox(height: 16),

            // For You - personalized recommendations
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'For You',
                    style: TextStyle(
                      color: ink,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => open(const ExploreScreen()),
                  child: const Text(
                    'See all',
                    style: TextStyle(color: clay, fontSize: 11),
                  ),
                ),
              ],
            ),

            if (loadingInterests)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator(color: clay)),
              )
            else
              SizedBox(
                height: 170,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: forYouPlaces.map((p) {
                    return InkWell(
                      onTap: () => open(PlaceDetailsScreen(place: p)),
                      child: Container(
                        width: 190,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              height: 116,
                              width: 190,
                              child: placePhoto(p.image),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 5, 8, 0),
                              child: Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Text(
                                p.region,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: soft,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
