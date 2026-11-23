import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/heritage.dart';
import '../../../core/widgets/js_components.dart';
import '../../discover/models/place_data.dart';
import '../../discover/screens/place_details_screen.dart';
import '../../discover/widgets/discover_widgets.dart';
import '../data/gem_stories.dart';
import 'gem_story_screen.dart';

/// Hidden gems (Figma K3): editorial list, first item as a large arch card,
/// the rest as arch-thumbnail rows on alternating surfaces.
class HiddenGemsScreen extends StatefulWidget {
  const HiddenGemsScreen({super.key});

  @override
  State<HiddenGemsScreen> createState() => _HiddenGemsScreenState();
}

class _HiddenGemsScreenState extends State<HiddenGemsScreen> {
  static const _regions = ['All regions', 'North', 'Central', 'South'];
  // Region of each curated place, for the filter chips.
  static const _regionOf = {
    'amra': 'Central',
    'touqan': 'North',
    'rainbow': 'Central',
    'petra': 'South',
    'dana': 'South',
    'mujib': 'Central',
  };
  static const _ids = [...hiddenGemIds, 'petra', 'dana', 'mujib'];

  String region = 'All regions';

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final gems = _ids
        .map(placeById)
        .whereType<PlaceData>()
        .where((p) => region == 'All regions' || _regionOf[p.id] == region)
        .toList();

    void open(PlaceData p) {
      final story = gemStories[p.id];
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => story == null ? PlaceDetailsScreen(place: p) : GemStoryScreen(place: p, story: story),
        ),
      );
    }

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Hidden gems', 'كنوز مخفية')),
      bottomNavigationBar: DiscoverNav(selected: 1, onTap: (_) {}),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          JsLabel(
            'Places most visitors drive past — chosen with local guides.',
            role: JsText.bodyM,
            color: c.textSecondary,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _regions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => JsChip(
                label: _regions[i],
                selected: region == _regions[i],
                onTap: () => setState(() => region = _regions[i]),
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (gems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: JsLabel('No hidden gems in this region yet.',
                  role: JsText.bodyM,
                  color: c.textSecondary,
                  align: TextAlign.center),
            ),
          for (var i = 0; i < gems.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: i == 0
                  ? _FeaturedGem(place: gems[i], onTap: () => open(gems[i]))
                  : _GemRow(
                      place: gems[i],
                      alt: i.isOdd,
                      onTap: () => open(gems[i]),
                    ),
            ),
        ],
      ),
    );
  }
}

class _FeaturedGem extends StatelessWidget {
  const _FeaturedGem({required this.place, required this.onTap});

  final PlaceData place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JsRadius.lg),
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 200,
              child: ArchClip(
                topRadiusFactor: 0.29,
                bottomRadius: 0,
                child: SizedBox.expand(child: placePhoto(place.image)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  JsLabel(place.region.toUpperCase(),
                      role: JsText.caps, color: c.textAccent),
                  JsLabel(place.name, role: JsText.h2),
                  const SizedBox(height: 2),
                  JsLabel(place.description,
                      role: JsText.bodyS, color: c.textSecondary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GemRow extends StatelessWidget {
  const _GemRow({required this.place, required this.alt, required this.onTap});

  final PlaceData place;
  final bool alt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Material(
      color: alt ? c.ablaqLight : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JsRadius.lg),
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 84,
                height: 96,
                child: ArchClip(
                  topRadiusFactor: 0.5,
                  bottomRadius: 4,
                  child: SizedBox.expand(child: placePhoto(place.image)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    JsLabel(place.region.toUpperCase(),
                        role: JsText.caps, color: c.textAccent),
                    JsLabel(place.name, role: JsText.h3, maxLines: 2),
                    JsLabel(place.description,
                        role: JsText.bodyS,
                        color: c.textSecondary,
                        maxLines: 3),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
