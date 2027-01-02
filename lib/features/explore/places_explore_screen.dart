import 'package:flutter/material.dart';

import '../../core/data/backend.dart';
import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_components.dart';
import '../../core/widgets/v5_kit.dart';
import '../bookings/screens/group_trips_screen.dart' show GroupTripsScreen;
import '../discover/data/discover_store.dart';
import '../discover/models/discover_item.dart';
import '../discover/widgets/category_widgets.dart';
import '../experiences/screens/experiences_screen.dart';
import '../food/screens/restaurants_screen.dart';
import '../hidden_gems/screens/hidden_gems_screen.dart';
import '../map/screens/explore_map_screen.dart';
import '../passport/data/passport_catalog.dart';
import '../passport/screens/passport_detail_screens.dart';
import '../transport/screens/getting_there_screen.dart';

/// Explore tab (Figma V5 · X1): find places and activities.
///
/// The category chips and the search field filter the list on this page;
/// neither opens another screen. Only a card (details), a region or a
/// shortcut navigates. This screen stays mounted underneath, so Back returns
/// to the same category, search text and scroll position.
class PlacesExploreScreen extends StatefulWidget {
  const PlacesExploreScreen({super.key});

  @override
  State<PlacesExploreScreen> createState() => _PlacesExploreScreenState();
}

class _PlacesExploreScreenState extends State<PlacesExploreScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  final _headerKey = GlobalKey();
  final _store = DiscoverCatalogStore.instance;
  DiscoverCategory? _category;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

  void _select(DiscoverCategory? c) {
    if (c == _category) return;
    setState(() => _category = c);
    // Deep in a long list: show the new results from the top, right under
    // the pinned chips.
    final header = _headerKey.currentContext?.size?.height;
    if (_scroll.hasClients && header != null && _scroll.offset > header) _scroll.jumpTo(header);
  }

  void _clearSearch() => setState(_search.clear);

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final barHeight = DiscoverCategoryBar.heightOf(context) + 16;
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        bottom: false,
        child: JsReadableWidth(
          child: ListenableBuilder(
            listenable: _store,
            builder: (context, _) {
              final query = _search.text;
              final browsing = _category == null && query.trim().isEmpty;
              final items = filterDiscover(_store.items, category: _category, query: query);
              return CustomScrollView(
                controller: _scroll,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      key: _headerKey,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                      child: Column(children: [
                        Row(children: [
                          Expanded(child: JsLabel(context.tr('Places in Jordan', 'أماكن بالأردن'), role: JsText.h2)),
                          IconButton(
                            tooltip: context.tr('Map', 'الخريطة'),
                            icon: const Icon(Icons.map_outlined),
                            onPressed: () => _push(const ExploreMapScreen()),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        _SearchField(controller: _search, onChanged: (_) => setState(() {}), onClear: _clearSearch),
                      ]),
                    ),
                  ),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _PinnedBar(
                      height: barHeight,
                      color: c.canvas,
                      child: DiscoverCategoryBar(
                        selected: _category,
                        onSelected: _select,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                    ),
                  ),
                  if (browsing) _pad(_browse(context)),
                  if (!_store.isLoaded)
                    _pad(DiscoverLoading(failed: _store.hasFailed))
                  else ...[
                    _pad(DiscoverResultsHeader(items: items, category: _category), top: browsing ? 24 : 12),
                    if (items.isEmpty)
                      _pad(DiscoverEmpty(
                        category: _category,
                        query: query,
                        onClearSearch: _clearSearch,
                        onShowAll: () => _select(null),
                      )),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: FadeOnChange(
                        value: _category,
                        builder: (context, opacity) => SliverFadeTransition(
                          opacity: opacity,
                          sliver: SliverList.builder(
                            itemCount: items.length,
                            itemBuilder: (_, i) => DiscoverCard(key: ValueKey(items[i].id), item: items[i]),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (!browsing) _pad(_shortcuts(context), top: 16),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _pad(Widget child, {double top = 0}) =>
      SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(20, top, 20, 0), child: child));

  Widget _browse(BuildContext context) {
    final tile = 80 + MediaQuery.textScalerOf(context).scale(64);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JsSectionHeader(
          title: context.tr('Regions', 'المناطق'),
          action: context.tr('Map', 'الخريطة'),
          onAction: () => _push(const ExploreMapScreen()),
        ),
        const SizedBox(height: 6),
        JsHScroll(height: tile, children: [
          for (final r in PassportCatalog.regions)
            SizedBox(
              width: 130,
              child: InkWell(
                borderRadius: BorderRadius.circular(JsRadius.xl),
                onTap: () => _push(RegionScreen(regionId: r.id)),
                child: JsRegionTile(
                  photo: JsImages.forRegion(r.id),
                  ink: r.inkLight,
                  height: tile,
                  title: r.name(context),
                  subtitle: jsPlaces(context, PassportCatalog.stampsIn(r.id).length),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 20),
        _shortcuts(context),
      ]);
  }

  Widget _shortcuts(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JsSectionHeader(title: context.tr('Plan on your own', 'خطّط بنفسك')),
        const SizedBox(height: 8),
        DiscoverShortcuts(items: [
          (Icons.diamond_outlined, context.tr('Hidden gems', 'جواهر خفية'), () => _push(const HiddenGemsScreen())),
          (Icons.map_outlined, context.tr('Map', 'الخريطة'), () => _push(const ExploreMapScreen())),
          (Icons.restaurant_outlined, context.tr('Food', 'الأكل'), () => _push(const RestaurantsScreen())),
          if (Backend.showsSamples)
            (Icons.local_activity_outlined, context.tr('Experiences', 'التجارب'), () => _push(const ExperiencesScreen()))
          else
            (Icons.groups_2_outlined, context.tr('Guides’ trips', 'رحلات المرشدين'), () => _push(const GroupTripsScreen())),
          (Icons.directions_bus_outlined, context.tr('Getting around', 'التنقّل'), () => _push(const GettingThereScreen())),
        ]),
      ]);
}

/// Search box that filters this page while typing.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged, required this.onClear});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    OutlineInputBorder border(Color color) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(JsRadius.lg), borderSide: BorderSide(color: color));
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: JsType.of(context, JsText.bodyM, color: c.textPrimary),
      decoration: InputDecoration(
        filled: true,
        fillColor: c.surface,
        hintText: context.tr('Places, regions, things to do', 'أماكن، مناطق، أشياء للقيام بها'),
        hintStyle: JsType.of(context, JsText.bodyM, color: c.textTertiary),
        prefixIcon: Icon(Icons.search, size: 20, color: c.textSecondary),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(tooltip: context.tr('Clear search', 'امسح البحث'), icon: const Icon(Icons.close, size: 18), onPressed: onClear),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: border(c.border),
        focusedBorder: border(c.focusRing),
      ),
    );
  }
}

class _PinnedBar extends SliverPersistentHeaderDelegate {
  const _PinnedBar({required this.height, required this.color, required this.child});
  final double height;
  final Color color;
  final Widget child;

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      ColoredBox(color: color, child: Center(child: child));

  @override
  bool shouldRebuild(_PinnedBar old) => old.child != child || old.height != height || old.color != color;
}
