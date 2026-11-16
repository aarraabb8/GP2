import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';
import 'results_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const String recentSearchesKey = 'recent_place_searches';

  final TextEditingController controller = TextEditingController();

  List<String> recent = [];

  @override
  void initState() {
    super.initState();
    loadRecentSearches();
  }

  Future<void> loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(recentSearchesKey) ?? [];

    if (!mounted) return;

    setState(() {
      recent = saved;
    });
  }

  Future<void> saveRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(recentSearchesKey, recent);
  }

  Future<void> search(String value) async {
    final term = value.trim();

    if (term.isEmpty) return;

    setState(() {
      recent.removeWhere((item) => item.toLowerCase() == term.toLowerCase());

      recent.insert(0, term);

      if (recent.length > 5) {
        recent = recent.take(5).toList();
      }
    });

    await saveRecentSearches();

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResultsScreen(query: term)),
    );
  }

  Future<void> removeRecentSearch(String term) async {
    setState(() {
      recent.remove(term);
    });

    await saveRecentSearches();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final term = controller.text.trim().toLowerCase();

    final suggestions = demoPlaces
        .where((place) {
          return term.isEmpty ||
              place.name.toLowerCase().contains(term) ||
              place.region.toLowerCase().contains(term) ||
              place.category.toLowerCase().contains(term);
        })
        .take(4)
        .toList();

    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            // Search bar
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 45,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: ink),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search, color: soft, size: 19),

                        const SizedBox(width: 8),

                        Expanded(
                          child: TextField(
                            controller: controller,
                            autofocus: true,
                            textInputAction: TextInputAction.search,
                            onChanged: (_) {
                              setState(() {});
                            },
                            onSubmitted: search,
                            decoration: const InputDecoration(
                              hintText: 'Search places',
                              border: InputBorder.none,
                              isDense: true,
                              hintStyle: TextStyle(fontSize: 12),
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: clay, fontSize: 12),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // Suggestions title
            const Text(
              'SUGGESTIONS',
              style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1),
            ),

            const SizedBox(height: 8),

            // Suggestions list
            if (suggestions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'No suggestions found',
                  style: TextStyle(color: soft, fontSize: 12),
                ),
              ),

            ...suggestions.map(
              (place) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: sand,
                  child: Icon(
                    Icons.location_on_outlined,
                    color: clay,
                    size: 18,
                  ),
                ),
                title: Text(
                  place.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  place.region,
                  style: const TextStyle(fontSize: 11, color: soft),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: soft,
                  size: 17,
                ),
                onTap: () => search(place.name),
              ),
            ),

            const SizedBox(height: 15),

            // Recent searches title
            const Text(
              'RECENT',
              style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1),
            ),

            const SizedBox(height: 8),

            if (recent.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No recent searches yet',
                  style: TextStyle(color: soft, fontSize: 12),
                ),
              ),

            // Recent searches list
            ...recent.map(
              (item) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history, color: soft, size: 18),
                title: Text(item, style: const TextStyle(fontSize: 12)),
                trailing: IconButton(
                  icon: const Icon(Icons.close, color: soft, size: 17),
                  onPressed: () => removeRecentSearch(item),
                ),
                onTap: () => search(item),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
