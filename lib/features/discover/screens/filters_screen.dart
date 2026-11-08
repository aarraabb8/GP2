import 'package:flutter/material.dart';
import '../widgets/discover_widgets.dart';

class FiltersScreen extends StatefulWidget {
  const FiltersScreen({super.key});
  @override State<FiltersScreen> createState() => _FiltersScreenState();
}
class _FiltersScreenState extends State<FiltersScreen> {
  String activity = 'All';
  String region = 'All';
  RangeValues price = const RangeValues(20, 50);
  Widget chips(List<String> values, String selected, ValueChanged<String> change) =>
    Wrap(spacing: 7, runSpacing: 8, children: values.map((s) => ChoiceChip(label: Text(s),
      selected: selected == s, onSelected: (_) => change(s), showCheckmark: false,
      selectedColor: ink, backgroundColor: Colors.white,
      labelStyle: TextStyle(fontSize: 11, color: selected == s ? Colors.white : ink))).toList());
  @override Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: cream, borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
    padding: EdgeInsets.fromLTRB(20, 17, 20, MediaQuery.of(context).viewInsets.bottom + 25),
    child: SafeArea(top: false, child: Column(mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: edge,
          borderRadius: BorderRadius.circular(4)))),
        const SizedBox(height: 15),
        Row(children: [const Expanded(child: Text('Filters', style: TextStyle(fontFamily: 'Georgia',
          fontWeight: FontWeight.bold, fontSize: 21))),
          IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, size: 19))]),
        const Text('ACTIVITY', style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1)),
        const SizedBox(height: 9),
        chips(['All','Hiking','Culture','Camping','Nature'], activity,
          (v) => setState(() => activity = v)),
        const SizedBox(height: 18),
        const Text('REGION', style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1)),
        const SizedBox(height: 9),
        chips(['All','Amman','Ajloun','Wadi Musa','Wadi Rum','Tafilah','Madaba'], region,
          (v) => setState(() => region = v)),
        const SizedBox(height: 18),
        const Text('PRICE (DEMO)', style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1)),
        RangeSlider(values: price, min: 0, max: 100, activeColor: clay,
          onChanged: (v) => setState(() => price = v)),
        Text('JOD ${price.start.round()} – ${price.end.round()}',
          style: const TextStyle(fontSize: 11, color: soft)),
        const SizedBox(height: 14),
        Row(children: [TextButton(onPressed: () => setState(() {
          activity = 'All'; region = 'All'; price = const RangeValues(20, 50);
        }), child: const Text('Reset', style: TextStyle(color: clay))),
          const SizedBox(width: 12), Expanded(child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: ink, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, {'activity':activity, 'region':region}),
            child: const Text('Show places')))]),
      ])));
}
