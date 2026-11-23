import 'package:flutter/material.dart';

import '../models/place_data.dart';
import '../../../core/widgets/maps_coming_soon.dart';
import '../widgets/discover_widgets.dart';

import 'place_details_screen.dart';
import 'home_screen.dart';
import 'explore_screen.dart';
import 'saved_screen.dart';
import 'search_screen.dart';
import '../../../core/theme/js_palette.dart';

class MapScreen extends StatefulWidget {
  final List<PlaceData>? places;

  const MapScreen({super.key, this.places});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  bool listMode = false;

  List<PlaceData> get places => widget.places ?? demoPlaces;

  void openPlace(PlaceData place) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PlaceDetailsScreen(place: place)),
    );
  }

  void openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );
  }

  void handleNavigation(int index) {
    if (index == 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ExploreScreen()),
      );
    } else if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else if (index == 3) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SavedScreen()),
      );
    } else {
      openDiscoverTab(context, index, current: 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JsPalette.surfaceAlt,
      bottomNavigationBar: DiscoverNav(selected: 1, onTap: handleNavigation),
      body: SafeArea(
        child: Stack(
          children: [
            // Search and map/list controls
            Positioned(
              left: 18,
              right: 18,
              top: 18,
              child: Column(
                children: [
                  InkWell(
                    onTap: openSearch,
                    child: Container(
                      height: 43,
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      decoration: BoxDecoration(
                        color: JsPalette.surface,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search, color: soft, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Search the map',
                              style: TextStyle(color: soft, fontSize: 12),
                            ),
                          ),
                          Icon(Icons.tune, color: soft, size: 18),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: false, label: Text('Map')),
                            ButtonSegment(value: true, label: Text('List')),
                          ],
                          selected: {listMode},
                          onSelectionChanged: (selection) {
                            setState(() {
                              listMode = selection.first;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (!listMode)
              // MAPS ARE DEFERRED: no painted map or demo pins until real
              // maps are implemented. The list view below is unchanged.
              Positioned.fill(
                top: 125,
                child: MapsComingSoon(
                  actionLabel: 'Show places as a list',
                  onAction: () => setState(() => listMode = true),
                ),
              )
            else
              Positioned.fill(
                top: 125,
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    if (places.isEmpty)
                      Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(
                          child: Text(
                            'No matching places yet',
                            style: TextStyle(color: soft),
                          ),
                        ),
                      ),

                    ...places.map(
                      (place) => PlaceTile(
                        place: place,
                        onOpen: () => openPlace(place),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
