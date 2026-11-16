import 'package:flutter/material.dart';

import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';

import 'place_details_screen.dart';
import 'location_permission_screen.dart';
import 'home_screen.dart';
import 'explore_screen.dart';
import 'saved_screen.dart';
import 'search_screen.dart';

class MapScreen extends StatefulWidget {
  final List<PlaceData>? places;

  const MapScreen({super.key, this.places});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  bool listMode = false;
  int selectedIndex = 0;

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
      showDiscoverPending(context, index == 2 ? 'Trips' : 'Profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedPlace = places.isEmpty
        ? null
        : places[selectedIndex.clamp(0, places.length - 1)];

    return Scaffold(
      backgroundColor: const Color(0xFFECE5D6),
      bottomNavigationBar: DiscoverNav(selected: 1, onTap: handleNavigation),
      body: SafeArea(
        child: Stack(
          children: [
            // Figma-style map background
            Positioned.fill(child: CustomPaint(painter: _MapBackground())),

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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: const Row(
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

            if (!listMode) ...[
              // Interactive demo pins
              if (places.isNotEmpty)
                Positioned(
                  left: 70,
                  top: 205,
                  child: _Pin(
                    selected: selectedIndex == 0,
                    onTap: () {
                      setState(() => selectedIndex = 0);
                    },
                  ),
                ),

              if (places.length > 1)
                Positioned(
                  right: 80,
                  top: 270,
                  child: _Pin(
                    selected: selectedIndex == 1,
                    onTap: () {
                      setState(() => selectedIndex = 1);
                    },
                  ),
                ),

              if (places.length > 2)
                Positioned(
                  left: 130,
                  bottom: 235,
                  child: _Pin(
                    selected: selectedIndex == 2,
                    onTap: () {
                      setState(() => selectedIndex = 2);
                    },
                  ),
                ),

              // Location button
              Positioned(
                right: 20,
                bottom: 180,
                child: FloatingActionButton.small(
                  heroTag: 'mapLocationButton',
                  backgroundColor: Colors.white,
                  foregroundColor: ink,
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => const LocationPermissionScreen(),
                    );
                  },
                  child: const Icon(Icons.near_me_outlined),
                ),
              ),

              // Selected place card
              if (selectedPlace != null)
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 18,
                  child: PlaceTile(
                    place: selectedPlace,
                    onOpen: () => openPlace(selectedPlace),
                  ),
                ),

              if (places.isEmpty)
                const Center(
                  child: Text(
                    'No matching places on the map',
                    style: TextStyle(color: soft, fontSize: 12),
                  ),
                ),
            ] else
              Positioned.fill(
                top: 125,
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    if (places.isEmpty)
                      const Padding(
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

class _Pin extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;

  const _Pin({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: CircleAvatar(
        radius: selected ? 19 : 15,
        backgroundColor: selected ? ink : Colors.white,
        child: Icon(
          Icons.location_on,
          color: selected ? Colors.white : clay,
          size: selected ? 23 : 19,
        ),
      ),
    );
  }
}

class _MapBackground extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(-20, size.height * .3)
      ..cubicTo(
        size.width * .3,
        size.height * .28,
        size.width * .2,
        size.height * .62,
        size.width + 20,
        size.height * .58,
      );

    canvas.drawPath(path, road);

    final second = Path()
      ..moveTo(size.width * .2, -20)
      ..cubicTo(
        size.width * .3,
        size.height * .4,
        size.width * .18,
        size.height * .5,
        size.width * .6,
        size.height + 20,
      );

    canvas.drawPath(second, road);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .8, size.height * .53),
        width: 140,
        height: 85,
      ),
      Paint()..color = const Color(0xFFE8DCC5),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
