import 'package:flutter/material.dart';
import '../models/place_data.dart';

const cream = Color(0xFFF8F5EE);
const ink = Color(0xFF292724);
const clay = Color(0xFFB75A3C);
const soft = Color(0xFF8B857B);
const edge = Color(0xFFE6DED1);
const sand = Color(0xFFEDE3D2);

Widget placePhoto(String path, {double? width, double? height}) => Image.asset(
  path, width: width, height: height, fit: BoxFit.cover,
  errorBuilder: (_, __, ___) => Container(width: width, height: height, color: sand,
    child: const Icon(Icons.landscape_outlined, color: clay, size: 34)),
);

class DiscoverStore extends ChangeNotifier {
  DiscoverStore._();
  static final DiscoverStore instance = DiscoverStore._();
  final Set<String> favorites = {'petra', 'dana', 'ajloun', 'deadsea'};
  bool isSaved(String id) => favorites.contains(id);
  void toggle(String id) { if (!favorites.add(id)) favorites.remove(id); notifyListeners(); }
}

class PlaceTile extends StatelessWidget {
  final PlaceData place;
  final VoidCallback onOpen;
  const PlaceTile({super.key, required this.place, required this.onOpen});
  @override Widget build(BuildContext context) => InkWell(
    onTap: onOpen,
    child: Container(
      margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(12), child: placePhoto(place.image, width: 82, height: 77)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(place.name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ink)),
          const SizedBox(height: 5),
          Row(children: [const Icon(Icons.location_on_outlined, size: 12, color: soft), const SizedBox(width: 2),
            Expanded(child: Text(place.region, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: soft)))]),
          const SizedBox(height: 7),
          Text('★ ${place.rating} (64)    JOD ${place.price}',
            style: const TextStyle(fontSize: 11, color: ink, fontWeight: FontWeight.w600)),
        ])),
        AnimatedBuilder(animation: DiscoverStore.instance, builder: (context, _) => IconButton(
          onPressed: () => DiscoverStore.instance.toggle(place.id),
          icon: Icon(DiscoverStore.instance.isSaved(place.id) ? Icons.favorite : Icons.favorite_border,
            color: DiscoverStore.instance.isSaved(place.id) ? clay : soft, size: 19))),
      ]),
    ),
  );
}

class DiscoverNav extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onTap;
  const DiscoverNav({super.key, required this.selected, required this.onTap});
  @override Widget build(BuildContext context) {
    const labels = ['Home', 'Explore', 'Trips', 'Saved', 'Profile'];
    const icons = [Icons.home_outlined, Icons.explore_outlined, Icons.calendar_month_outlined,
      Icons.favorite_border, Icons.person_outline];
    return Container(
      decoration: const BoxDecoration(color: cream, border: Border(top: BorderSide(color: edge))),
      child: SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(5, (i) => InkWell(onTap: () => onTap(i),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(color: selected == i ? sand : Colors.transparent,
                  borderRadius: BorderRadius.circular(12)),
                child: Icon(icons[i], color: selected == i ? clay : soft, size: 20)),
              const SizedBox(height: 3),
              Text(labels[i], style: TextStyle(fontSize: 10, color: selected == i ? clay : soft)),
            ]))),
        ),
      )),
    );
  }
}

void showDiscoverPending(BuildContext context, String name) =>
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$name will be connected later')));
