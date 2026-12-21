import 'package:flutter/material.dart';

import '../models/discover_item.dart';
import '../models/live_destination.dart';
import '../models/place_data.dart';
import '../widgets/discover_detail_view.dart';
import '../widgets/discover_widgets.dart';
import '../widgets/live_destination_view.dart';
import '../../trips/trip_actions.dart';
import 'gallery_screen.dart';

import '../../guides_providers/models/provider_data.dart';
import '../../guides_providers/screens/guide_details_screen.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/theme/js_palette.dart';

class PlaceDetailsScreen extends StatelessWidget {
  final PlaceData place;

  const PlaceDetailsScreen({super.key, required this.place});

  // Get Hamza from the existing guide data.
  GuideInfo get localGuide {
    return demoGuides.firstWhere((guide) => guide.name == 'Hamza Al-Zawahra');
  }

  // Open the correct guide details.
  void openGuideDetails(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GuideDetailsScreen(guide: localGuide)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = place;
    if (item is LiveDestination) return LiveDestinationView(item: item);
    if (item is DiscoverItem) return DiscoverDetailView(item: item);

    final guide = localGuide;

    return Scaffold(
      backgroundColor: cream,

      // Bottom booking section
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
          color: cream,
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'From',
                    style: TextStyle(color: soft, fontSize: 10),
                  ),
                  Text(
                    'JOD ${place.price}',
                    style: TextStyle(
                      color: ink,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => planTripForPlace(context, place),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ink,
                    foregroundColor: JsPalette.onPrimary,
                    minimumSize: const Size(0, 48),
                  ),
                  child: const Text('Plan your trip'),
                ),
              ),
            ],
          ),
        ),
      ),

      body: CustomScrollView(
        slivers: [
          // Place image header
          SliverAppBar(
            expandedHeight: 365,
            pinned: true,
            backgroundColor: ink,
            leading: const Padding(
              padding: EdgeInsetsDirectional.only(start: 8),
              child: Center(child: JsBackButton(onDark: true)),
            ),
            leadingWidth: 60,
            actions: [
              AnimatedBuilder(
                animation: DiscoverStore.instance,
                builder: (_, __) {
                  return IconButton(
                    onPressed: () {
                      DiscoverStore.instance.toggle(place.id);
                    },
                    icon: CircleAvatar(
                      backgroundColor: const Color(0x66000000),
                      child: Icon(
                        DiscoverStore.instance.isSaved(place.id)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  );
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  placePhoto(place.image),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GalleryScreen(place: place),
                          ),
                        );
                      },
                      icon: const Icon(Icons.photo_library_outlined, size: 14),
                      label: const Text('8 photos'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: JsPalette.surface,
                        foregroundColor: ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Place information
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: TextStyle(
                      fontFamily: 'CormorantGaramond',
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: ink,
                    ),
                  ),

                  const SizedBox(height: 7),

                  Text(
                    '⌖ ${place.region}     ★ ${place.rating} (128)   Hidden gem',
                    style: TextStyle(color: soft, fontSize: 11),
                  ),

                  const SizedBox(height: 18),

                  // Trip information
                  Row(
                    children: [
                      _info(Icons.access_time, '6 hrs', 'Duration'),
                      const SizedBox(width: 9),
                      _info(Icons.terrain, 'Moderate', 'Difficulty'),
                      const SizedBox(width: 9),
                      _info(Icons.groups_outlined, 'Up to 8', 'Group'),
                    ],
                  ),

                  const SizedBox(height: 18),

                  Text(
                    place.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: soft,
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Local Guide section
                  Text(
                    'Local guide',
                    style: TextStyle(
                      color: ink,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Clickable guide card
                  InkWell(
                    borderRadius: BorderRadius.circular(15),
                    onTap: () => openGuideDetails(context),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: JsPalette.surface,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        children: [
                          ClipOval(
                            child: placePhoto(
                              guide.image,
                              width: 45,
                              height: 45,
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  guide.name,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  guide.languages,
                                  style: TextStyle(
                                    color: soft,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Icon(Icons.chevron_right, color: soft),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Trip information card
  Widget _info(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
        decoration: BoxDecoration(
          color: sand,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: clay, size: 18),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(label, style: TextStyle(fontSize: 10, color: soft)),
          ],
        ),
      ),
    );
  }
}
