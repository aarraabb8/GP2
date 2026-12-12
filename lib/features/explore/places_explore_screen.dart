import 'package:flutter/material.dart';

import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_components.dart';
import '../../core/widgets/v5_kit.dart';
import '../discover/models/place_data.dart';
import '../discover/screens/place_details_screen.dart';
import '../discover/screens/search_screen.dart';
import '../food/data/restaurant_catalog.dart';
import '../food/screens/restaurants_screen.dart';
import '../hidden_gems/data/gem_stories.dart';
import '../hidden_gems/screens/gem_story_screen.dart';
import '../hidden_gems/screens/hidden_gems_screen.dart';
import '../map/screens/explore_map_screen.dart';
import '../passport/data/passport_catalog.dart';
import '../passport/data/passport_repository.dart';
import '../passport/screens/passport_detail_screens.dart';
import '../transport/screens/transport_estimator_screen.dart';

/// Explore tab (Figma V5 · X1): places, regions and hidden gems.
///
/// Filters: All shows regions and hidden gems; Nature / History / Adventure
/// list the Passport places of that theme; Food opens the researched food
/// list. Every place here is also a free Passport stamp.
class PlacesExploreScreen extends StatefulWidget {
  const PlacesExploreScreen({super.key});

  @override
  State<PlacesExploreScreen> createState() => _PlacesExploreScreenState();
}

enum _Filter { all, nature, history, adventure, hidden }

class _PlacesExploreScreenState extends State<PlacesExploreScreen> {
  _Filter _filter = _Filter.all;

  void _push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

  StampTheme? get _theme => switch (_filter) {
        _Filter.all => null,
        _Filter.nature => StampTheme.nature,
        _Filter.history => StampTheme.heritage,
        _Filter.adventure => StampTheme.adventure,
        _Filter.hidden => StampTheme.hidden,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final labels = {
      _Filter.all: context.tr('All', 'الكل'),
      _Filter.nature: context.tr('Nature', 'طبيعة'),
      _Filter.history: context.tr('History', 'تاريخ'),
      _Filter.adventure: context.tr('Adventure', 'مغامرة'),
      _Filter.hidden: context.tr('Hidden', 'خفية'),
    };
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: JsReadableWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Row(children: [
                Expanded(child: JsLabel(context.tr('Explore Jordan', 'استكشف الأردن'), role: JsText.h2)),
                IconButton(
                  tooltip: context.tr('Map', 'الخريطة'),
                  icon: const Icon(Icons.map_outlined),
                  onPressed: () => _push(const ExploreMapScreen()),
                ),
              ]),
              const SizedBox(height: 10),
              JsSearchBar(
                hint: context.tr('Places, regions, things to do', 'أماكن، مناطق، أشياء للقيام بها'),
                onTap: () => _push(const SearchScreen()),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final f in _Filter.values) ...[
                    JsChip(label: labels[f]!, selected: _filter == f, onTap: () => setState(() => _filter = f)),
                    const SizedBox(width: 8),
                  ],
                  JsChip(label: context.tr('Food spots', 'أماكن الأكل'), selected: false, onTap: () => _push(const RestaurantsScreen())),
                ]),
              ),
              const SizedBox(height: 20),
              if (_theme == null) ..._allView(context) else ..._themeView(context, _theme!),
              const SizedBox(height: 24),
              JsSectionHeader(title: context.tr('Plan on your own', 'خطّط بنفسك')),
              const SizedBox(height: 6),
              _LinkRow(icon: Icons.map_outlined, title: context.tr('Map', 'الخريطة'), sub: context.tr('Places, food & what’s near you', 'أماكن وأكل وما هو قريب منك'), onTap: () => _push(const ExploreMapScreen())),
              _LinkRow(icon: Icons.restaurant_outlined, title: context.tr('Food', 'الأكل'), sub: context.tr('${RestaurantCatalog.all.length} researched places', '${RestaurantCatalog.all.length} مكانًا موثّقًا'), onTap: () => _push(const RestaurantsScreen())),
              _LinkRow(icon: Icons.directions_bus_outlined, title: context.tr('Getting around', 'التنقّل'), sub: context.tr('Fare estimates with sources', 'تقدير الأجرة مع المصادر'), onTap: () => _push(const TransportEstimatorScreen())),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _allView(BuildContext context) {
    final c = context.js;
    final regions = PassportCatalog.regions;
    final gems = [for (final id in hiddenGemIds) placeById(id)].whereType<PlaceData>().toList();
    return [
      JsSectionHeader(
        title: context.tr('Regions', 'المناطق'),
        action: context.tr('Map', 'الخريطة'),
        onAction: () => _push(const ExploreMapScreen()),
      ),
      const SizedBox(height: 6),
      LayoutBuilder(builder: (context, box) {
        final cols = box.maxWidth > 560 ? 3 : 2;
        final w = (box.maxWidth - 12 * (cols - 1)) / cols;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final r in regions)
            SizedBox(
              width: w,
              child: InkWell(
                borderRadius: BorderRadius.circular(JsRadius.xl),
                onTap: () => _push(RegionScreen(regionId: r.id)),
                child: JsPhoto(
                  JsImages.forPlace(r.nameEn),
                  height: 150,
                  semanticLabel: r.name(context),
                  overlay: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    JsLabel(r.name(context), role: JsText.title, color: jsOnImage, maxLines: 2),
                    JsLabel(context.tr('${PassportCatalog.stampsIn(r.id).length} places', '${PassportCatalog.stampsIn(r.id).length} أماكن'), role: JsText.bodyS, color: jsOnImage),
                  ]),
                ),
              ),
            ),
        ]);
      }),
      const SizedBox(height: 24),
      JsSectionHeader(
        title: context.tr('Hidden gems', 'جواهر خفية'),
        action: context.tr('See all', 'عرض الكل'),
        onAction: () => _push(const HiddenGemsScreen()),
      ),
      JsLabel(context.tr('Lesser-known places locals recommend. Each one is sourced and dated.', 'أماكن أقل شهرة يوصي بها أهل البلد. لكل منها مصدر وتاريخ.'),
          role: JsText.bodyS, color: c.textTertiary),
      for (final p in gems)
        _PlaceRow(
          title: p.name,
          sub: '${p.region} · ${p.category}',
          badge: context.tr('Stamp available', 'ختم متاح'),
          onTap: () {
            final story = gemStories[p.id];
            _push(story == null ? PlaceDetailsScreen(place: p) : GemStoryScreen(place: p, story: story));
          },
        ),
    ];
  }

  List<Widget> _themeView(BuildContext context, StampTheme theme) {
    final stamps = PassportCatalog.stamps.where((s) => s.theme == theme).toList();
    final store = PassportStore.instance;
    return [
      JsSectionHeader(title: context.tr('${stamps.length} places', '${stamps.length} أماكن')),
      for (final s in stamps)
        _PlaceRow(
          title: s.name(context),
          sub: PassportCatalog.region(s.regionId).name(context),
          badge: store.isCollected(s.id) ? context.tr('Collected', 'تم الجمع') : context.tr('Stamp available', 'ختم متاح'),
          collected: store.isCollected(s.id),
          onTap: () => _push(StampDetailScreen(stampId: s.id)),
        ),
    ];
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({required this.title, required this.sub, required this.badge, required this.onTap, this.collected = false});
  final String title, sub, badge;
  final VoidCallback onTap;
  final bool collected;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              JsLabel(title, role: JsText.labelL),
              JsLabel(sub, role: JsText.bodyS, color: c.textSecondary),
              const SizedBox(height: 6),
              JsBadge(badge, tone: collected ? JsTone.success : JsTone.brand),
            ]),
          ),
          Icon(Icons.chevron_right, color: c.textTertiary),
        ]),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.title, required this.sub, required this.onTap});
  final IconData icon;
  final String title, sub;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
        child: Icon(icon, color: c.textBrand),
      ),
      title: Text(title),
      subtitle: Text(sub),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
