import 'package:flutter/material.dart';
import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';
import 'results_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override State<SearchScreen> createState() => _SearchScreenState();
}
class _SearchScreenState extends State<SearchScreen> {
  final controller = TextEditingController();
  final recent = <String>['Petra sunrise', 'Dana camping'];
  @override void dispose() { controller.dispose(); super.dispose(); }
  void search(String value) {
    final term = value.trim();
    if (term.isEmpty) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => ResultsScreen(query: term)));
  }
  @override Widget build(BuildContext context) {
    final term = controller.text.trim().toLowerCase();
    final suggestions = demoPlaces.where((p) => term.isEmpty ||
      p.name.toLowerCase().contains(term) || p.region.toLowerCase().contains(term)).take(4).toList();
    return Scaffold(backgroundColor: cream, body: SafeArea(child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24), children: [
      Row(children: [Expanded(child: Container(height: 45, padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25),
          border: Border.all(color: ink)), child: Row(children: [const Icon(Icons.search, color: soft, size: 19),
          const SizedBox(width: 8), Expanded(child: TextField(controller: controller, autofocus: true,
            onChanged: (_) => setState(() {}), onSubmitted: search,
            decoration: const InputDecoration(hintText: 'Search places', border: InputBorder.none,
              isDense: true, hintStyle: TextStyle(fontSize: 12)), style: const TextStyle(fontSize: 13)))]))),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel',
          style: TextStyle(color: clay, fontSize: 12)))]),
      const SizedBox(height: 22),
      const Text('SUGGESTIONS', style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1)),
      const SizedBox(height: 8),
      ...suggestions.map((p) => ListTile(dense: true, contentPadding: EdgeInsets.zero,
        leading: const CircleAvatar(backgroundColor: sand, child: Icon(Icons.location_on_outlined, color: clay, size: 18)),
        title: Text(p.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        subtitle: Text(p.region, style: const TextStyle(fontSize: 11, color: soft)),
        trailing: const Icon(Icons.chevron_right, color: soft, size: 17),
        onTap: () => search(p.name))),
      const SizedBox(height: 15),
      const Text('RECENT', style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1)),
      ...recent.map((term) => ListTile(dense: true, contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.history, color: soft, size: 18),
        title: Text(term, style: const TextStyle(fontSize: 12)),
        trailing: IconButton(icon: const Icon(Icons.close, color: soft, size: 17),
          onPressed: () => setState(() => recent.remove(term))),
        onTap: () => search(term))),
    ])));
  }
}
