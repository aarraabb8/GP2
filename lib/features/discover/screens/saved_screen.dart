import 'package:flutter/material.dart';
import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';
import 'place_details_screen.dart';
import 'home_screen.dart';
import 'explore_screen.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});
  @override State<SavedScreen> createState() => _SavedScreenState();
}
class _SavedScreenState extends State<SavedScreen> {
  String category = 'All';
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: cream,
    bottomNavigationBar: DiscoverNav(selected: 3, onTap: (i) {
      if (i == 0) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      else if (i == 1) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ExploreScreen()));
      else if (i != 3) showDiscoverPending(context, i == 2 ? 'Trips' : 'Profile');
    }),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 25), children: [
      const Text('Saved', style: TextStyle(fontFamily: 'Georgia', fontSize: 31,
        fontWeight: FontWeight.bold, color: ink)),
      const SizedBox(height: 17),
      SizedBox(height: 35, child: ListView(scrollDirection: Axis.horizontal,
        children: ['All','Hiking','Culture','Food','Camping','Nature'].map((c) => Padding(
          padding: const EdgeInsets.only(right: 7), child: ChoiceChip(
            label: Text(c), selected: category == c,
            onSelected: (_) => setState(() => category = c), showCheckmark: false,
            selectedColor: ink, backgroundColor: Colors.white,
            labelStyle: TextStyle(fontSize: 11, color: category == c ? Colors.white : ink)))).toList())),
      const SizedBox(height: 17),
      AnimatedBuilder(animation: DiscoverStore.instance, builder: (_, __) {
        final items = demoPlaces.where((p) => DiscoverStore.instance.isSaved(p.id) &&
          (category == 'All' || p.category == category)).toList();
        return Column(children: [
          if (items.isEmpty) const Padding(padding: EdgeInsets.all(30),
            child: Text('No saved places in this category', style: TextStyle(color: soft))),
          ...items.map((p) => PlaceTile(place: p, onOpen: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => PlaceDetailsScreen(place: p))))),
        ]);
      }),
    ])),
  );
}
