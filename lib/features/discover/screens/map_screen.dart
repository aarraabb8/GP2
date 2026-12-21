import 'package:flutter/material.dart';

import '../models/place_data.dart';
import '../../map/widgets/jordan_map_view.dart';
import '../widgets/discover_widgets.dart';

import 'place_details_screen.dart';
import 'home_screen.dart';
import 'explore_screen.dart';
import 'saved_screen.dart';
import 'search_screen.dart';
import '../../../core/theme/js_palette.dart';
import '../../../core/widgets/js_components.dart';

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
                              context.tr('Search the map', 'ابحث في الخريطة'),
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
                          segments: [
                            ButtonSegment(value: false, label: Text(context.tr('Map', 'الخريطة'))),
                            ButtonSegment(value: true, label: Text(context.tr('List', 'القائمة'))),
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
              // Real map (flutter_map). Pins = researched restaurant towns;
              // demo places have no verified coordinates so they stay in List.
              Positioned.fill(
                top: 125,
                child: Stack(
                  children: [
                    const Positioned.fill(child: JordanMapView()),
                    // The result list is not plotted (demo places have no verified
                    // coordinates), so say what the pins are.
                    if (widget.places != null)
                      PositionedDirectional(
                        start: 12,
                        end: 12,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: JsPalette.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            context.tr(
                              'Your ${places.length} results are not pinned on this map yet. The pins show towns with researched restaurants. Use List to see your results.',
                              'نتائجك (${places.length}) لا تظهر على هذه الخريطة بعد. الدبابيس تُظهر مدنًا فيها مطاعم موثّقة المصدر. اختر القائمة لرؤية النتائج.',
                            ),
                            style: TextStyle(color: JsPalette.text, fontSize: 12, height: 1.35),
                          ),
                        ),
                      ),
                  ],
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
                            context.tr('No matching places yet', 'لا توجد أماكن مطابقة بعد'),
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
