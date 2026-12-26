import 'package:flutter/material.dart';
import '../data/discover_store.dart';
import '../models/discover_item.dart';
import '../widgets/discover_widgets.dart';
import 'place_details_screen.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/widgets/js_components.dart';
import '../widgets/category_widgets.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});
  @override State<SavedScreen> createState() => _SavedScreenState();
}
class _SavedScreenState extends State<SavedScreen> {
  DiscoverCategory? category;

  @override
  void initState() {
    super.initState();
    DiscoverCatalogStore.instance.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
    // Hearts added on another device since the app started.
    DiscoverStore.instance.loadFavorites();
  }

  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.js.canvas,
    // Opened from Profile → Saved places (no longer a root tab), so it has
    // a back button instead of the tab bar.
    appBar: JsTopBar(title: context.tr('Saved places', 'الأماكن المحفوظة')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 25), children: [
      DiscoverCategoryBar(selected: category, onSelected: (c) => setState(() => category = c)),
      const SizedBox(height: 17),
      AnimatedBuilder(animation: Listenable.merge([DiscoverStore.instance, DiscoverCatalogStore.instance]), builder: (_, __) {
        final items = filterDiscover(DiscoverCatalogStore.instance.items, category: category)
          .where((p) => DiscoverStore.instance.isSaved(p.id)).toList();
        return Column(children: [
          if (items.isEmpty) Padding(padding: EdgeInsets.all(30),
            child: Text(category == null
                ? context.tr('No saved places yet. Tap the heart on a place to keep it here.', 'لا أماكن محفوظة بعد. اضغط القلب على أي مكان ليُحفظ هنا.')
                : context.tr('No saved places in this category', 'لا أماكن محفوظة في هذه الفئة'), style: TextStyle(color: soft))),
          ...items.map((p) => PlaceTile(place: p, onOpen: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => PlaceDetailsScreen(place: p))))),
        ]);
      }),
    ])),
  );
}
