import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/discover_store.dart';
import '../../../core/widgets/js_components.dart';
import '../widgets/discover_widgets.dart';
import 'results_screen.dart';
import '../../../core/theme/js_palette.dart';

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
    DiscoverCatalogStore.instance.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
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
    final suggestions = DiscoverCatalogStore.instance.items
        .where((place) => place.matches(controller.text))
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
                      color: JsPalette.surface,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: ink),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search, color: soft, size: 19),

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
                            decoration: InputDecoration(
                              hintText: context.tr('Search places', 'ابحث عن أماكن'),
                              border: InputBorder.none,
                              isDense: true,
                              hintStyle: const TextStyle(fontSize: 12),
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
                  child: Text(
                    context.tr('Cancel', 'إلغاء'),
                    style: TextStyle(color: clay, fontSize: 12),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // Suggestions title
            Text(
              context.tr('SUGGESTIONS', 'اقتراحات'),
              style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1),
            ),

            const SizedBox(height: 8),

            // Suggestions list
            if (suggestions.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  context.tr('No suggestions found', 'لا توجد اقتراحات'),
                  style: TextStyle(color: soft, fontSize: 12),
                ),
              ),

            ...suggestions.map(
              (place) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: sand,
                  child: Icon(
                    Icons.location_on_outlined,
                    color: clay,
                    size: 18,
                  ),
                ),
                title: Text(
                  place.nameOf(context),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  place.locationOf(context),
                  style: TextStyle(fontSize: 11, color: soft),
                ),
                trailing: Icon(
                  Icons.chevron_right,
                  color: soft,
                  size: 17,
                ),
                onTap: () => search(place.nameOf(context)),
              ),
            ),

            const SizedBox(height: 15),

            // Recent searches title
            Text(
              context.tr('RECENT', 'عمليات البحث الأخيرة'),
              style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1),
            ),

            const SizedBox(height: 8),

            if (recent.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  context.tr('No recent searches yet', 'لا توجد عمليات بحث حديثة'),
                  style: TextStyle(color: soft, fontSize: 12),
                ),
              ),

            // Recent searches list
            ...recent.map(
              (item) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.history, color: soft, size: 18),
                title: Text(item, style: const TextStyle(fontSize: 12)),
                trailing: IconButton(
                  icon: Icon(Icons.close, color: soft, size: 17),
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
