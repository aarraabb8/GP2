import 'package:flutter/material.dart';
import '../../../core/widgets/v5_kit.dart';

import '../data/discover_store.dart';
import '../models/discover_item.dart';
import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';

import 'filters_screen.dart';
import 'place_details_screen.dart';
import 'map_screen.dart';
import '../../../core/theme/js_palette.dart';
import '../../../core/widgets/js_components.dart';
import '../../suggest_place/suggest_place_screen.dart';

class ResultsScreen extends StatefulWidget {
  final String query;

  /// Opens the filters sheet as soon as the results show (the Filters
  /// button on Home).
  final bool openFiltersOnStart;

  const ResultsScreen({super.key, this.query = '', this.openFiltersOnStart = false});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  String activity = 'All';
  String region = 'All';

  static const fullPriceRange = RangeValues(0, 100);
  RangeValues price = fullPriceRange;

  @override
  void initState() {
    super.initState();
    DiscoverCatalogStore.instance.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
    if (widget.openFiltersOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) openFilters();
      });
    }
  }

  List<PlaceData> get filteredPlaces {
    return DiscoverCatalogStore.instance.items.where((place) {
      // Search by name, region, category or description, in both languages
      final textMatch = place.matches(widget.query);

      // Activity filter
      final activityMatch =
          activity == 'All' ||
          place.category.toLowerCase() == activity.toLowerCase();

      // Region filter
      final regionMatch =
          region == 'All' ||
          place.region.toLowerCase().contains(region.toLowerCase());

      // Price filter
      final placePrice = double.tryParse(place.price);

      // The untouched slider means "any price", also above its maximum.
      final priceMatch =
          price == fullPriceRange ||
          placePrice != null &&
              placePrice >= price.start &&
              placePrice <= price.end;

      return textMatch && activityMatch && regionMatch && priceMatch;
    }).toList();
  }

  Future<void> openFilters() async {
    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FiltersScreen(
        initialActivity: activity,
        initialRegion: region,
        initialPrice: price,
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      activity = result['activity'] ?? 'All';
      region = result['region'] ?? 'All';

      final minPrice = double.tryParse(result['minPrice'] ?? '');

      final maxPrice = double.tryParse(result['maxPrice'] ?? '');

      if (minPrice != null && maxPrice != null) {
        price = RangeValues(minPrice, maxPrice);
      }
    });
  }

  void openMap(List<PlaceData> matches) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MapScreen(places: matches)),
    );
  }

  void openPlaceDetails(PlaceData place) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PlaceDetailsScreen(place: place)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matches = filteredPlaces;

    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: Column(
          children: [
            // Search header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 15, 20, 10),
              child: InkWell(
                onTap: () => Navigator.pop(context),
                child: Container(
                  height: 43,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                    color: JsPalette.surface,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search, size: 18, color: soft),

                      const SizedBox(width: 9),

                      Expanded(
                        child: Text(
                          widget.query.isEmpty ? context.tr('Search places', 'ابحث عن الأماكن') : widget.query,
                          style: TextStyle(fontSize: 12, color: soft),
                        ),
                      ),

                      // The tune icon opens the filters; the rest of the bar
                      // goes back to the search.
                      Semantics(
                        button: true,
                        label: context.tr('Filters', 'الفلاتر'),
                        child: InkWell(
                          onTap: openFilters,
                          borderRadius: BorderRadius.circular(18),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(Icons.tune, size: 18, color: soft),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Quick activity filters
            SizedBox(
              height: 37,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  ...DiscoverCategory.values.map((c) => (c.nameEn, c.label(context))).map(
                    ((String, String) option) {
                    final (category, label) = option;
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 7),
                      child: ActionChip(
                        label: Text(label),
                        onPressed: () {
                          setState(() {
                            activity = activity == category ? 'All' : category;
                          });
                        },
                        backgroundColor: activity == category
                            ? ink
                            : JsPalette.surface,
                        labelStyle: TextStyle(
                          color: activity == category ? JsPalette.onPrimary : ink,
                          fontSize: 11,
                        ),
                      ),
                    );
                    },
                  ),

                  // Open advanced filters
                  ActionChip(
                    label: Text(context.tr('Filters', 'الفلاتر')),
                    onPressed: openFilters,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Results count + Map button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    jsPlaces(context, matches.length),
                    style: TextStyle(color: soft, fontSize: 11),
                  ),

                  const Spacer(),

                  TextButton(
                    onPressed: () => openMap(matches),
                    child: Text(
                      context.tr('Map', 'الخريطة'),
                      style: TextStyle(color: clay, fontSize: 12),
                    ),
                  ),

                  Text(
                    context.tr('  •  List', '  •  القائمة'),
                    semanticsLabel: context.tr('List', 'القائمة'),
                    style: TextStyle(color: ink, fontSize: 12),
                  ),
                ],
              ),
            ),

            // Results list
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                children: [
                  if (matches.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(30),
                      child: Column(
                        children: [
                          Text(
                            context.tr('No matching places yet', 'لا أماكن مطابقة بعد'),
                            style: TextStyle(color: soft),
                          ),
                          const SizedBox(height: 8),
                          // Figma page 01 flow 9: Suggest a place from an empty search.
                          TextButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const SuggestPlaceScreen()),
                            ),
                            icon: const Icon(Icons.add_location_alt_outlined),
                            label: Text(context.tr('Can’t find it? Suggest a place', 'لم تجده؟ اقترح مكانًا')),
                          ),
                        ],
                      ),
                    ),

                  ...matches.map(
                    (place) => PlaceTile(
                      place: place,
                      onOpen: () => openPlaceDetails(place),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
