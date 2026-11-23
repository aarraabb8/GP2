import 'package:flutter/material.dart';
import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';
import 'place_details_screen.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/theme/js_palette.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});
  @override State<SavedScreen> createState() => _SavedScreenState();
}
class _SavedScreenState extends State<SavedScreen> {
  String category = 'All';
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.js.canvas,
    // Opened from Profile → Saved places (no longer a root tab), so it has
    // a back button instead of the tab bar.
    appBar: JsTopBar(title: context.tr('Saved places', 'الأماكن المحفوظة')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 25), children: [
      SizedBox(height: 35, child: ListView(scrollDirection: Axis.horizontal,
        children: ['All','Hiking','Culture','Food','Camping','Nature'].map((c) => Padding(
          padding: const EdgeInsets.only(right: 7), child: ChoiceChip(
            label: Text(c), selected: category == c,
            onSelected: (_) => setState(() => category = c), showCheckmark: false,
            selectedColor: ink, backgroundColor: JsPalette.surface,
            labelStyle: TextStyle(fontSize: 11, color: category == c ? JsPalette.onPrimary : ink)))).toList())),
      const SizedBox(height: 17),
      AnimatedBuilder(animation: DiscoverStore.instance, builder: (_, __) {
        final items = demoPlaces.where((p) => DiscoverStore.instance.isSaved(p.id) &&
          (category == 'All' || p.category == category)).toList();
        return Column(children: [
          if (items.isEmpty) Padding(padding: EdgeInsets.all(30),
            child: Text('No saved places in this category', style: TextStyle(color: soft))),
          ...items.map((p) => PlaceTile(place: p, onOpen: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => PlaceDetailsScreen(place: p))))),
        ]);
      }),
    ])),
  );
}
