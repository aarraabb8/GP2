import 'package:flutter/material.dart';
import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';
import 'place_details_screen.dart';
import 'location_permission_screen.dart';

// Visual Figma-style map placeholder, not a live geographical map.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override State<MapScreen> createState() => _MapScreenState();
}
class _MapScreenState extends State<MapScreen> {
  bool listMode = false;
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFECE5D6),
    bottomNavigationBar: DiscoverNav(selected: 1, onTap: (i) {
      if (i == 1) Navigator.pop(context);
      else showDiscoverPending(context, ['Home','Explore','Trips','Saved','Profile'][i]);
    }),
    body: SafeArea(child: Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _MapBackground())),
      Positioned(left: 18, right: 18, top: 18, child: Column(children: [
        InkWell(onTap: () => Navigator.pop(context), child: Container(height: 43,
          padding: const EdgeInsets.symmetric(horizontal: 13), decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(25)),
          child: const Row(children: [Icon(Icons.search, color: soft, size: 18),
            SizedBox(width: 8), Expanded(child: Text('Search the map',
              style: TextStyle(color: soft, fontSize: 12))), Icon(Icons.tune, color: soft, size: 18)]))),
        const SizedBox(height: 12),
        Row(children: [Expanded(child: SegmentedButton<bool>(segments: const [
          ButtonSegment(value: false, label: Text('Map')),
          ButtonSegment(value: true, label: Text('List'))],
          selected: {listMode}, onSelectionChanged: (s) => setState(() => listMode = s.first)))]),
      ])),
      if (!listMode) ...[
        const Positioned(left: 70, top: 205, child: _Pin()),
        const Positioned(right: 80, top: 270, child: _Pin()),
        const Positioned(left: 130, bottom: 235, child: _Pin()),
        Positioned(right: 20, bottom: 180, child: FloatingActionButton.small(
          backgroundColor: Colors.white, foregroundColor: ink,
          onPressed: () => showDialog(context: context,
            builder: (_) => const LocationPermissionScreen()),
          child: const Icon(Icons.near_me_outlined))),
        Positioned(left: 18, right: 18, bottom: 18,
          child: PlaceTile(place: demoPlaces[4], onOpen: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => PlaceDetailsScreen(place: demoPlaces[4]))))),
      ] else Positioned.fill(top: 125, child: ListView(padding: const EdgeInsets.all(18),
        children: demoPlaces.map((p) => PlaceTile(place: p, onOpen: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => PlaceDetailsScreen(place: p))))).toList())),
    ])),
  );
}
class _Pin extends StatelessWidget {
  const _Pin();
  @override Widget build(BuildContext context) => const CircleAvatar(radius: 15,
    backgroundColor: Colors.white, child: Icon(Icons.location_on, color: clay, size: 19));
}
class _MapBackground extends CustomPainter {
  @override void paint(Canvas canvas, Size size) {
    final road = Paint()..color = Colors.white..strokeWidth = 5..style = PaintingStyle.stroke;
    final path = Path()..moveTo(-20, size.height * .3)
      ..cubicTo(size.width * .3, size.height * .28, size.width * .2, size.height * .62,
        size.width + 20, size.height * .58);
    canvas.drawPath(path, road);
    final second = Path()..moveTo(size.width * .2, -20)
      ..cubicTo(size.width * .3, size.height * .4, size.width * .18, size.height * .5,
        size.width * .6, size.height + 20);
    canvas.drawPath(second, road);
    canvas.drawOval(Rect.fromCenter(center: Offset(size.width * .8, size.height * .53),
      width: 140, height: 85), Paint()..color = const Color(0xFFE8DCC5));
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
