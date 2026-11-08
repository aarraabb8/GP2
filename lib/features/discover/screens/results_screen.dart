import 'package:flutter/material.dart';
import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';
import 'filters_screen.dart';
import 'place_details_screen.dart';
import 'map_screen.dart';

class ResultsScreen extends StatefulWidget {
  final String query;
  const ResultsScreen({super.key, this.query = ''});
  @override State<ResultsScreen> createState() => _ResultsScreenState();
}
class _ResultsScreenState extends State<ResultsScreen> {
  String activity = 'All';
  String region = 'All';
  @override Widget build(BuildContext context) {
    final q = widget.query.toLowerCase().trim();
    final matches = demoPlaces.where((p) {
      final textMatch = q.isEmpty || p.name.toLowerCase().contains(q) ||
        p.region.toLowerCase().contains(q) || p.category.toLowerCase().contains(q) ||
        q == 'wadi' && p.name.toLowerCase().contains('wadi');
      return textMatch && (activity == 'All' || p.category == activity) &&
        (region == 'All' || p.region.toLowerCase().contains(region.toLowerCase()));
    }).toList();
    return Scaffold(backgroundColor: cream, body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 15, 20, 10), child: InkWell(
        onTap: () => Navigator.pop(context), child: Container(height: 43,
          padding: const EdgeInsets.symmetric(horizontal: 13), decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(25)),
          child: Row(children: [const Icon(Icons.search, size: 18, color: soft),
            const SizedBox(width: 9), Expanded(child: Text(widget.query.isEmpty ? 'Search places' : widget.query,
              style: const TextStyle(fontSize: 12, color: soft))),
            const Icon(Icons.tune, size: 18, color: soft)])))),
      SizedBox(height: 37, child: ListView(scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20), children: [
          ...['Hiking', 'Camping', 'Culture'].map((c) => Padding(padding: const EdgeInsets.only(right: 7),
            child: ActionChip(label: Text(c), onPressed: () => setState(() => activity = activity == c ? 'All' : c),
              backgroundColor: activity == c ? ink : Colors.white,
              labelStyle: TextStyle(color: activity == c ? Colors.white : ink, fontSize: 11)))),
          ActionChip(label: const Text('Filters'), onPressed: () async {
            final result = await showModalBottomSheet<Map<String,String>>(context: context,
              isScrollControlled: true, backgroundColor: Colors.transparent,
              builder: (_) => const FiltersScreen());
            if (result != null) setState(() {activity = result['activity'] ?? 'All'; region = result['region'] ?? 'All';});
          }),
        ])),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Row(children: [
        Text('${matches.length} places', style: const TextStyle(color: soft, fontSize: 11)),
        const Spacer(), TextButton(onPressed: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const MapScreen())), child: const Text('Map',
            style: TextStyle(color: clay, fontSize: 12))),
        const Text('  •  List', style: TextStyle(color: ink, fontSize: 12)),
      ])),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(20, 10, 20, 20), children: [
        if (matches.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(
          child: Text('No matching places yet', style: TextStyle(color: soft)))),
        ...matches.map((p) => PlaceTile(place: p,
          onOpen: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => PlaceDetailsScreen(place: p))))),
      ])),
    ])));
  }
}
