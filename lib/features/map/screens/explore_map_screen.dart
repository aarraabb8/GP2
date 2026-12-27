import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/demo/demo_mode.dart';
import '../../../core/maps/map_config.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../discover/data/discover_store.dart';
import '../../discover/screens/place_details_screen.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../food/screens/restaurants_screen.dart';
import '../../missions/services/location_service.dart';
import '../../passport/screens/passport_detail_screens.dart';
import '../data/map_points.dart';
import '../widgets/js_map.dart';

/// Explorer map (Figma MAPS · MP1–MP7): places, food and — in a demo session
/// only — demo experiences, with category filters, a marker preview, user
/// location with a manual-area fallback, and a list fallback.
class ExploreMapScreen extends StatefulWidget {
  const ExploreMapScreen({super.key, this.initialCategory, this.location, this.config, this.now});

  final MapCategory? initialCategory;

  /// Injectable for tests; defaults to the app's foreground location service.
  final LocationService? location;
  final MapConfig? config;
  final DateTime? now;

  @override
  State<ExploreMapScreen> createState() => _ExploreMapScreenState();
}

class _ExploreMapScreenState extends State<ExploreMapScreen> {
  final _map = MapController();
  late MapCategory? _only = widget.initialCategory;
  MapPoint? _selected;
  LatLng? _me;
  JordanTown? _manualArea;
  bool _locating = false;

  LocationService get _loc => widget.location ?? GeolocatorLocationService.instance;

  List<MapPoint> get _all => MapPoints.all(
        includeDemo: DemoMode.isActive,
        now: widget.now,
        catalogue: DiscoverCatalogStore.instance.items,
      );

  void _catalogueChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    DiscoverCatalogStore.instance.addListener(_catalogueChanged);
    DiscoverCatalogStore.instance.ensureLoaded();
  }

  @override
  void dispose() {
    DiscoverCatalogStore.instance.removeListener(_catalogueChanged);
    super.dispose();
  }

  List<MapPoint> get _visible => MapPoints.filter(_all, _only);

  Set<MapCategory> get _categories => {for (final p in _all) p.category};

  LatLng? get _origin => _me ?? (_manualArea == null ? null : LatLng(_manualArea!.lat, _manualArea!.lng));

  void _move(LatLng p, double zoom) {
    try {
      _map.move(p, zoom);
    } catch (_) {
      // Map not built (unavailable state) — nothing to move.
    }
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      var a = await _loc.availability();
      if (!mounted) return;
      if (a == LocationAvailability.denied) {
        final allow = await _askRationale();
        if (!mounted) return;
        if (allow == true) {
          a = await _loc.requestPermission();
        } else if (allow == false) {
          await _pickArea(reason: null);
          return;
        } else {
          return;
        }
      }
      if (!mounted) return;
      if (a != LocationAvailability.ready) {
        await _pickArea(reason: a);
        return;
      }
      final fix = await _loc.currentFix();
      if (!mounted) return;
      final p = LatLng(fix.latitude, fix.longitude);
      setState(() {
        _me = p;
        _manualArea = null;
      });
      _move(p, 12);
    } on LocationUnavailable catch (e) {
      if (mounted) await _pickArea(reason: e.availability);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// MP4: explain before the system prompt. true = allow, false = choose area.
  Future<bool?> _askRationale() => showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (ctx) {
          final c = ctx.js;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Icon(Icons.my_location, size: 32, color: c.textBrand),
                const SizedBox(height: 12),
                JsLabel(ctx.tr('Show what’s near you?', 'عرض ما هو قريب منك؟'), role: JsText.h2),
                const SizedBox(height: 8),
                JsLabel(
                  ctx.tr('JordanSide uses your location only while the app is open — to centre the map and show distances. It is never shared with guides or other users.',
                      'يستخدم JordanSide موقعك فقط أثناء فتح التطبيق — لتوسيط الخريطة وعرض المسافات. لا تتم مشاركته مع المرشدين أو المستخدمين.'),
                  role: JsText.bodyM,
                  color: c.textSecondary,
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Allow while using the app', 'السماح أثناء استخدام التطبيق'))),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Choose an area instead', 'اختر منطقة بدلًا من ذلك'))),
              ]),
            ),
          );
        },
      );

  /// MP5: location off or denied — choose an area manually.
  Future<void> _pickArea({required LocationAvailability? reason}) async {
    final town = await showModalBottomSheet<JordanTown>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final c = ctx.js;
        final blocked = reason == LocationAvailability.deniedForever || reason == LocationAvailability.serviceDisabled;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
              JsLabel(ctx.tr('Where are you exploring?', 'أين تستكشف؟'), role: JsText.h3),
              const SizedBox(height: 6),
              if (reason != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: c.warningBg, borderRadius: BorderRadius.circular(JsRadius.lg)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    JsLabel(
                      reason == LocationAvailability.serviceDisabled
                          ? ctx.tr('Location services are off', 'خدمات الموقع متوقفة')
                          : ctx.tr('Location permission is off', 'إذن الموقع متوقف'),
                      role: JsText.labelL,
                      color: c.warning,
                    ),
                    JsLabel(ctx.tr('That’s fine — pick an area and we’ll centre the map there.', 'لا بأس — اختر منطقة وسنوسّط الخريطة عليها.'), role: JsText.bodyS),
                    if (blocked && !kIsWeb)
                      TextButton(
                        onPressed: reason == LocationAvailability.serviceDisabled ? _loc.openLocationSettings : _loc.openAppSettings,
                        child: Text(ctx.tr('Open settings', 'فتح الإعدادات')),
                      ),
                  ]),
                ),
              const SizedBox(height: 8),
              for (final t in JordanTown.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_manualArea == t ? Icons.radio_button_checked : Icons.radio_button_off, color: c.textBrand),
                  title: Text(ctx.tr(t.nameEn, t.nameAr)),
                  onTap: () => Navigator.pop(ctx, t),
                ),
            ]),
          ),
        );
      },
    );
    if (town == null || !mounted) return;
    setState(() {
      _manualArea = town;
      _me = null;
    });
    _move(LatLng(town.lat, town.lng), 11);
  }

  void _showList() {
    final origin = _origin;
    const d = Distance();
    final pts = [..._visible];
    if (origin != null) {
      pts.sort((a, b) => d.as(LengthUnit.Meter, origin, a.position).compareTo(d.as(LengthUnit.Meter, origin, b.position)));
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.85),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            JsLabel(ctx.tr('${pts.length} on the map', '${pts.length} على الخريطة'), role: JsText.h3),
            for (final p in pts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(mapCategoryStyle(ctx, p.category).icon, color: mapCategoryStyle(ctx, p.category).color),
                title: Text(ctx.tr(p.titleEn, p.titleAr)),
                subtitle: Text([
                  ctx.tr(p.subtitleEn, p.subtitleAr),
                  if (origin != null) _km(ctx, d.as(LengthUnit.Meter, origin, p.position)),
                ].join(' · ')),
                onTap: () {
                  Navigator.pop(ctx);
                  _open(p);
                },
              ),
          ]),
        ),
      ),
    );
  }

  static String _km(BuildContext context, double m) {
    final s = m < 1000 ? '${m.round()} m' : '${(m / 1000).toStringAsFixed(m < 10000 ? 1 : 0)} km';
    return context.tr(s, s.replaceAll('km', 'كم').replaceAll(' m', ' م'));
  }

  void _open(MapPoint p) {
    Widget? page;
    switch (p.category) {
      case MapCategory.place:
        if (p.destination != null) {
          page = PlaceDetailsScreen(place: p.destination!);
        } else if (p.stampId != null) page = StampDetailScreen(stampId: p.stampId!);
      case MapCategory.food:
        page = RestaurantsScreen(initialTown: p.town);
      case MapCategory.experience:
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr('Demo listing — real experiences appear after providers are approved.',
              'تجربة تجريبية — تظهر التجارب الحقيقية بعد اعتماد المزوّدين.')),
        ));
    }
    if (page != null) Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page!));
  }

  Future<void> _directions(MapPoint p) async {
    final u = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${p.position.latitude},${p.position.longitude}');
    await launchUrl(u, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final cats = _categories;
    final visible = _visible;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Map', 'الخريطة')),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              JsChip(label: context.tr('All', 'الكل'), selected: _only == null, onTap: () => setState(() {
                    _only = null;
                    _selected = null;
                  })),
              for (final cat in MapCategory.values)
                if (cats.contains(cat)) ...[
                  const SizedBox(width: 8),
                  JsChip(label: mapCategoryLabel(context, cat), selected: _only == cat, onTap: () => setState(() {
                        _only = cat;
                        _selected = null;
                      })),
                ],
            ],
          ),
        ),
        Expanded(
          child: Stack(children: [
            Positioned.fill(
              child: JsMap(
                controller: _map,
                config: widget.config,
                points: visible,
                fitPoints: [for (final p in _all) p.position],
                selectedId: _selected?.id,
                me: _me,
                onSelect: (p) {
                  setState(() => _selected = p);
                  _move(p.position, math.max(_map.camera.zoom, 10)); // so close markers come apart
                },
                onMapTap: (_) => setState(() => _selected = null),
                onShowList: _showList,
              ),
            ),
            PositionedDirectional(
              top: 10,
              start: 12,
              child: _Pill(
                text: _manualArea != null
                    ? context.tr('Around ${_manualArea!.nameEn} · chosen manually', 'حول ${_manualArea!.nameAr} · اختيار يدوي')
                    : context.tr('${visible.length} on the map', '${visible.length} على الخريطة'),
              ),
            ),
            if ((widget.config ?? MapConfig.current).isAvailable)
              PositionedDirectional(
                end: 12,
                bottom: _selected == null ? 40 : 200,
                child: Column(children: [
                  _Fab(
                    icon: _locating ? Icons.hourglass_top : Icons.my_location,
                    label: context.tr('Show my location', 'اعرض موقعي'),
                    onTap: _locate,
                  ),
                  const SizedBox(height: 10),
                  _Fab(icon: Icons.list, label: context.tr('Show as list', 'اعرض كقائمة'), onTap: _showList),
                ]),
              ),
            if (_selected != null)
              PositionedDirectional(
                start: 12,
                end: 12,
                bottom: 24,
                child: _PreviewCard(
                  point: _selected!,
                  distance: _origin == null ? null : _km(context, const Distance().as(LengthUnit.Meter, _origin!, _selected!.position)),
                  onOpen: () => _open(_selected!),
                  onDirections: _selected!.approximate ? null : () => _directions(_selected!),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(JsRadius.pill),
        boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: JsLabel(text, role: JsText.labelM, color: c.textSecondary),
    );
  }
}

class _Fab extends StatelessWidget {
  const _Fab({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: c.surface,
        shape: const CircleBorder(),
        elevation: 3,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 48, height: 48, child: Icon(icon, color: c.textPrimary)),
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.point, required this.onOpen, this.onDirections, this.distance});
  final MapPoint point;
  final VoidCallback onOpen;
  final VoidCallback? onDirections;
  final String? distance;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final s = mapCategoryStyle(context, point.category);
    final open = switch (point.category) {
      MapCategory.place => point.stampId != null ? context.tr('Details & stamp', 'التفاصيل والختم') : context.tr('Details', 'التفاصيل'),
      MapCategory.food => context.tr('See places to eat', 'أماكن الأكل'),
      MapCategory.experience => context.tr('About this demo', 'عن هذه التجربة'),
    };
    return Material(
      color: c.surface,
      elevation: 6,
      borderRadius: BorderRadius.circular(JsRadius.xxl),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            CircleAvatar(radius: 20, backgroundColor: s.color, child: Icon(s.icon, color: Colors.white, size: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (point.isDemo) JsLabel(context.tr('DEMO', 'تجريبي'), role: JsText.caps, color: c.warning),
                JsLabel(context.tr(point.titleEn, point.titleAr), role: JsText.title, maxLines: 2),
                JsLabel(
                  [context.tr(point.subtitleEn, point.subtitleAr), if (distance != null) distance!].join(' · '),
                  role: JsText.bodyS,
                  color: c.textTertiary,
                  maxLines: 2,
                ),
                if (point.approximate)
                  JsLabel(context.tr('Approximate area', 'منطقة تقريبية'), role: JsText.bodyS, color: c.textTertiary),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            if (onDirections != null) ...[
              Expanded(child: OutlinedButton(onPressed: onDirections, child: Text(context.tr('Directions', 'الاتجاهات')))),
              const SizedBox(width: 8),
            ],
            Expanded(child: FilledButton(onPressed: onOpen, child: Text(open))),
          ]),
        ]),
      ),
    );
  }
}
