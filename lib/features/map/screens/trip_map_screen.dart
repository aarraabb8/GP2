import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../missions/data/mission_catalog.dart';
import '../../missions/mission_config.dart';
import '../../missions/screens/discovery_map_screen.dart' show PointSheet;
import '../../missions/services/geo.dart';
import '../../missions/services/location_service.dart';
import '../../missions/services/offline_map_store.dart';
import '../../missions/widgets/mission_widgets.dart' show sizeLabel, shortDateTime;
import '../data/map_points.dart';
import '../data/trip_map_store.dart';
import '../data/trip_map_tiles.dart';
import '../data/trip_route.dart';
import '../widgets/js_map.dart';
import '../widgets/trip_map_card.dart';

/// The map of one trip: its road, its stops and the stamp places on the way,
/// with the download that makes it work without internet. Once downloaded, the
/// map here is drawn from the device alone, also when there is a connection.
class TripMapScreen extends StatefulWidget {
  const TripMapScreen({super.key, required this.tripId, required this.title, required this.route});

  final String tripId;
  final String title;
  final TripRouteBuilder route;

  @override
  State<TripMapScreen> createState() => _TripMapScreenState();
}

class _TripMapScreenState extends State<TripMapScreen> {
  final store = TripMapStore.instance;
  final _map = MapController();
  LocationFix? _fix;
  bool _locating = false;
  String? _selected;

  // Planning the tiles of a long road takes a moment, so it is done once a route.
  String? _estimatedFor;
  int _estimate = 0;

  @override
  void initState() {
    super.initState();
    store.ensureLoaded();
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  int _sizeOf(TripRoute r) {
    if (_estimatedFor != r.signature) {
      _estimatedFor = r.signature;
      _estimate = estimateBytes(tilesForRoute(r));
    }
    return _estimate;
  }

  Future<void> _download(TripRoute route) async {
    var mobile = false;
    try {
      final types = await Connectivity().checkConnectivity();
      mobile = OfflineMapStore.instance.wifiOnly && types.contains(ConnectivityResult.mobile) && !types.contains(ConnectivityResult.wifi);
    } on Object {
      // Not known: the traveller asked for the download, so it starts.
    }
    if (!mounted) return;
    if (mobile) {
      final size = sizeLabel(context, _sizeOf(route));
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text(ctx.tr('Use mobile data?', 'استخدام بيانات الجوال؟')),
          content: Text(ctx.tr('You are not on Wi-Fi. This map is about $size.', 'إنت مش على Wi-Fi. حجم الخريطة تقريبًا $size.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Wait for Wi-Fi', 'انتظر Wi-Fi'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Download anyway', 'نزّل الآن'))),
          ],
        ),
      );
      if (go != true) return;
    }
    await store.download(route);
  }

  Future<void> _remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ctx.tr('Remove this map?', 'حذف هالخريطة؟')),
        content: Text(ctx.tr('Your trip and your stamps stay. You can download the map again.', 'رحلتك وأختامك بضلوا. بتقدر تنزّل الخريطة مرة ثانية.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Cancel', 'إلغاء'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Remove', 'حذف'))),
        ],
      ),
    );
    if (ok == true) await store.remove(widget.tripId);
  }

  Future<void> _locate() async {
    final off = context.tr('Location is off. Turn it on to see where you are. It works without internet.', 'الموقع مسكّر. شغّله عشان تشوف وين إنت. بشتغل بدون نت.');
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _locating = true);
    try {
      await GeolocatorLocationService.instance.requestPermission();
      final fix = await GeolocatorLocationService.instance.currentFix();
      if (!mounted) return;
      setState(() => _fix = fix);
      _map.move(LatLng(fix.latitude, fix.longitude), 14);
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(off)));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _show(RoutePoint p) {
    setState(() => _selected = p.id);
    _map.move(p.position, 14.5);
  }

  void _openStamp(RoutePoint p) {
    _show(p);
    final point = MissionCatalog.points.where((m) => m.stampId == p.id).firstOrNull;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.js.surface,
      builder: (ctx) => point != null
          ? PointSheet(
              point: point,
              fix: _fix,
              config: MissionConfig.standard,
              onLocate: () {
                Navigator.pop(ctx);
                _locate();
              },
            )
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(p.name(ctx), role: JsText.h2),
                  const SizedBox(height: 8),
                  JsLabel(
                    ctx.tr('A Passport stamp place. Collecting this stamp in the app is not open yet.', 'مكان ختم من الجواز. جمع هالختم من التطبيق لسا مش مفتوح.'),
                    role: JsText.bodyM,
                  ),
                ]),
              ),
            ),
    );
  }

  Future<void> _chooseTowns(TripRoute? route) async {
    final chosen = [
      for (final t in route?.towns ?? const <RoutePoint>[]) JordanTown.values.byName(t.id),
    ];
    final result = await showModalBottomSheet<List<JordanTown>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.js.surface,
      builder: (_) => _TownsSheet(chosen),
    );
    if (result != null) await store.setTowns(widget.tripId, result);
  }

  String? _away(RoutePoint p) {
    final f = _fix;
    if (f == null) return null;
    final far = formatDistance(distanceMeters(f.latitude, f.longitude, p.position.latitude, p.position.longitude), arabic: context.isRtl);
    return context.tr('$far away', 'على بعد $far');
  }

  MapPoint _marker(RoutePoint p, IconData icon, MapCategory category) => MapPoint(
      id: p.id, category: category, position: p.position, titleEn: p.nameEn, titleAr: p.nameAr, subtitleEn: '', subtitleAr: '', icon: icon);

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: bidi(widget.title)),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final map = store.of(widget.tripId);
          final route = widget.route(store.townsOf(widget.tripId)) ?? map?.route;
          if (route == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: JsNotice(
                  icon: Icons.route_outlined,
                  title: context.tr('Where are you going?', 'وين رايح؟'),
                  text: context.tr('This trip does not say it yet. Choose the towns and the app draws the road between them.',
                      'الرحلة لسا ما بتحكي وين. اختار المدن والتطبيق برسم الطريق بينهم.'),
                  action: context.tr('Choose the towns', 'اختار المدن'),
                  onAction: () => _chooseTowns(null),
                ),
              ),
            );
          }
          final region = route.area != null;
          final missing = stampsNotOnMap(route);
          return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(JsRadius.xl),
              child: SizedBox(
                // Shorter when the phone is sideways, so the page can still be
                // scrolled past the map to the download button.
                height: (MediaQuery.sizeOf(context).height * 0.55)
                    .clamp(160.0, 380.0),
                child: Stack(children: [
                  Positioned.fill(
                    child: JsMap(
                      key: ValueKey(route.signature),
                      controller: _map,
                      savedOnly: map?.isUsable ?? false,
                      initialCenter: route.bounds.firstOrNull ?? jordanCentre,
                      initialZoom: 11,
                      fitPoints: route.bounds,
                      route: route.road,
                      ways: route.ways,
                      stops: [for (final t in route.towns) MapStop(t.position, t.name(context))],
                      points: [
                        for (final p in route.places) _marker(p, Icons.place, MapCategory.experience),
                        for (final p in route.stamps) _marker(p, Icons.approval_outlined, MapCategory.place),
                      ],
                      selectedId: _selected,
                      onSelect: (m) {
                        final stamp = route.stamps.where((s) => s.id == m.id).firstOrNull;
                        if (stamp != null) return _openStamp(stamp);
                        setState(() => _selected = m.id);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(content: Text(context.tr(m.titleEn, m.titleAr))));
                      },
                      me: _fix == null ? null : LatLng(_fix!.latitude, _fix!.longitude),
                    ),
                  ),
                  PositionedDirectional(
                    top: 10,
                    end: 10,
                    child: IconButton.filled(
                      tooltip: context.tr('Where am I', 'وين أنا'),
                      onPressed: _locating ? null : _locate,
                      icon: Icon(_locating ? Icons.more_horiz : Icons.my_location),
                    ),
                  ),
                  if (map?.isUsable ?? false)
                    PositionedDirectional(
                      top: 14,
                      start: 10,
                      child: JsBadge(context.tr('Works without internet', 'بتشتغل بدون نت'), tone: JsTone.success, icon: Icons.offline_pin_outlined),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            _DownloadPanel(
              map: map,
              changed: map != null && map.route.signature != route.signature,
              size: map?.isReady ?? false ? 0 : _sizeOf(route),
              onDownload: () => _download(route),
              onPause: () => store.pause(widget.tripId),
              onRemove: _remove,
            ),
            if (!region) ...[
              const SizedBox(height: 22),
              JsSectionHeader(
                title: context.tr('The road', 'الطريق'),
                action: context.tr('Change', 'غيّر'),
                onAction: () => _chooseTowns(route),
              ),
              const SizedBox(height: 4),
              if (route.km > 0)
                JsLabel(
                  context.tr('${route.km} km by road. The line follows real roads but does not guide you turn by turn.',
                      '${route.km} كم بالسيارة. الخط ماشي على طرق حقيقية بس ما بعطيك توجيه خطوة بخطوة.'),
                  role: JsText.bodyS,
                  color: c.textSecondary,
                ),
              for (final (i, t) in route.towns.indexed)
                _Row(
                  leading: CircleAvatar(radius: 14, backgroundColor: c.primary, child: Text('${i + 1}', style: TextStyle(color: c.textOnBrand, fontSize: 13))),
                  title: t.name(context),
                  subtitle: _away(t),
                  onTap: () => _show(t),
                ),
            ],
            const SizedBox(height: 22),
            JsLabel(context.tr('Stamp places', 'أماكن الأختام'), role: JsText.h3),
            const SizedBox(height: 4),
            if (route.stamps.isEmpty)
              JsLabel(
                context.tr('There are no stamp places on this road. The map works the same.', 'ما في أماكن أختام على هالطريق. الخريطة بتشتغل عادي.'),
                role: JsText.bodyS,
                color: c.textSecondary,
              ),
            for (final s in route.stamps)
              _Row(leading: Icon(Icons.approval_outlined, color: c.textBrand), title: s.name(context), subtitle: _away(s), onTap: () => _openStamp(s)),
            if (missing.isNotEmpty)
              JsLabel(
                context.tr('Not on the map because its place is not verified: ${missing.map((s) => s.nameEn).join(', ')}',
                    'مش على الخريطة لأنه الموقع لسا مش متحقق منه: ${missing.map((s) => s.nameAr).join('، ')}'),
                role: JsText.bodyS,
                color: c.textTertiary,
              ),
            if (route.places.isNotEmpty) ...[
              const SizedBox(height: 22),
              JsLabel(context.tr('Places', 'أماكن'), role: JsText.h3),
              for (final p in route.places) _Row(leading: Icon(Icons.place_outlined, color: c.textAccent), title: p.name(context), subtitle: _away(p), onTap: () => _show(p)),
            ],
          ]);
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.leading, required this.title, this.subtitle, required this.onTap});
  final Widget leading;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: SizedBox(width: 28, child: Center(child: leading)),
          title: JsLabel(title, role: JsText.labelL),
          subtitle: subtitle == null ? null : JsLabel(subtitle!, role: JsText.bodyS, color: context.js.textSecondary),
          onTap: onTap,
        ),
      );
}

class _DownloadPanel extends StatelessWidget {
  const _DownloadPanel({required this.map, required this.changed, required this.size, required this.onDownload, required this.onPause, required this.onRemove});
  final TripMap? map;

  /// The trip goes somewhere else than the saved map.
  final bool changed;
  final int size;
  final VoidCallback onDownload, onPause, onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final m = map;
    if (m == null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FilledButton.icon(
          onPressed: onDownload,
          icon: const Icon(Icons.download_for_offline_outlined),
          label: Text(context.tr('Download the map · about ${sizeLabel(context, size)}', 'نزّل الخريطة · تقريبًا ${sizeLabel(context, size)}')),
        ),
        const SizedBox(height: 6),
        JsLabel(
          context.tr('Do it before you leave. Keep the app open until it is done.', 'نزّلها قبل ما تطلع، وخلّي التطبيق مفتوح لحد ما تخلص.'),
          role: JsText.bodyS,
          color: c.textSecondary,
        ),
      ]);
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(JsRadius.xl), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JsLabel(tripMapStatus(context, m), role: JsText.title),
        if (m.savedAt != null && !m.isBusy)
          JsLabel(context.tr('Saved ${shortDateTime(context, m.savedAt!)}', 'انحفظت ${shortDateTime(context, m.savedAt!)}'), role: JsText.bodyS, color: c.textSecondary),
        if (m.isReady && m.lessDetail)
          JsLabel(context.tr('A long road: parts of it have fewer small streets.', 'الطريق طويل: في أجزاء منه شوارعها الصغيرة أقل.'), role: JsText.bodyS, color: c.textSecondary),
        if (!m.isReady) ...[
          const SizedBox(height: 10),
          LinearProgressIndicator(value: m.total == 0 ? null : m.progress, minHeight: 6, borderRadius: BorderRadius.circular(3), color: c.primary, backgroundColor: c.surfaceAlt),
        ],
        if (changed && m.isReady) ...[
          const SizedBox(height: 8),
          JsLabel(context.tr('The trip changed after this download.', 'الرحلة تغيّرت بعد التنزيل.'), role: JsText.bodyS, color: c.warning),
        ],
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          if (m.isBusy)
            TripMapStore.instance.isStopping(m.route.id)
                ? OutlinedButton(onPressed: null, child: Text(context.tr('Pausing…', 'عم توقف…')))
                : OutlinedButton(onPressed: onPause, child: Text(context.tr('Pause', 'إيقاف مؤقت')))
          else if (!m.isReady)
            FilledButton(onPressed: onDownload, child: Text(context.tr('Continue', 'كمّل')))
          else
            changed
                ? FilledButton(onPressed: onDownload, child: Text(context.tr('Update the map', 'حدّث الخريطة')))
                : const SizedBox.shrink(),
          if (!m.isBusy) TextButton(onPressed: onRemove, child: Text(context.tr('Remove', 'حذف'), style: TextStyle(color: c.danger))),
        ]),
      ]),
    );
  }
}

/// Choosing the towns of a trip in the order they are visited.
class _TownsSheet extends StatefulWidget {
  const _TownsSheet(this.chosen);
  final List<JordanTown> chosen;

  @override
  State<_TownsSheet> createState() => _TownsSheetState();
}

class _TownsSheetState extends State<_TownsSheet> {
  late final _chosen = [...widget.chosen];

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            JsLabel(context.tr('The towns of your trip', 'مدن رحلتك'), role: JsText.h2),
            const SizedBox(height: 4),
            JsLabel(context.tr('Tap them in the order you visit them, from where you start.', 'اكبس عليهم بالترتيب اللي رح تزورهم فيه، من مكان ما بتبلّش.'),
                role: JsText.bodyS, color: context.js.textSecondary),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final t in JordanTown.values)
                FilterChip(
                  selected: _chosen.contains(t),
                  showCheckmark: false,
                  avatar: _chosen.contains(t) ? CircleAvatar(child: Text('${_chosen.indexOf(t) + 1}')) : null,
                  label: Text(context.tr(t.nameEn, t.nameAr)),
                  onSelected: (on) => setState(() => on ? _chosen.add(t) : _chosen.remove(t)),
                ),
            ]),
            const SizedBox(height: 16),
            FilledButton(onPressed: _chosen.isEmpty ? null : () => Navigator.pop(context, _chosen), child: Text(context.tr('Draw the road', 'ارسم الطريق'))),
          ]),
        ),
      );
}
