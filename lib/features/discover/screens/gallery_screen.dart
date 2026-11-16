import 'package:flutter/material.dart';
import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';

class GalleryScreen extends StatefulWidget {
  final PlaceData place;
  const GalleryScreen({super.key, required this.place});
  @override State<GalleryScreen> createState() => _GalleryScreenState();
}
class _GalleryScreenState extends State<GalleryScreen> {
  int selected = 0;
  @override Widget build(BuildContext context) {
    final images = [widget.place.image,
      'assets/images/discover/wadi_rum_dunes.png',
      'assets/images/discover/dana_village.png',
      'assets/images/discover/mujib_siq.png',
      'assets/images/discover/wadi_rum_camp.png',
      'assets/images/discover/jordan_food.png'];
    return Scaffold(backgroundColor: ink, body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [IconButton(onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 19)),
          Expanded(child: Text('${selected + 1} / ${images.length}', textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 12))),
          const SizedBox(width: 48)])),
      Expanded(child: GestureDetector(onHorizontalDragEnd: (details) => setState(() {
        if ((details.primaryVelocity ?? 0) < 0) selected = (selected + 1) % images.length;
        else selected = (selected - 1 + images.length) % images.length;
      }), child: Center(child: placePhoto(images[selected], width: double.infinity)))),
      SizedBox(height: 83, child: ListView.separated(scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(10), itemCount: images.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (_, i) => InkWell(onTap: () => setState(() => selected = i),
          child: Container(width: 66, decoration: BoxDecoration(
            border: Border.all(color: selected == i ? Colors.white : Colors.transparent, width: 2),
            borderRadius: BorderRadius.circular(9)),
            clipBehavior: Clip.antiAlias, child: placePhoto(images[i]))))),
    ])));
  }
}
