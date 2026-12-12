import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../../map/data/map_points.dart';
import '../../map/widgets/js_map.dart';
import '../data/mission_catalog.dart';
import '../mission_config.dart';
import '../models/discovery_point.dart';
import '../models/mission_visit.dart';
import '../services/geo.dart';
import '../services/location_service.dart';
import '../services/mission_visit_store.dart';
import '../widgets/mission_widgets.dart';
import 'mission_camera_screen.dart';
import 'mission_visit_screen.dart';

/// Figma B1 "Discovery map" with the C1 / C2 point sheet.
///
/// The interactive map (MapTiler via flutter_map) shows the region's points;
/// tapping one opens its sheet. Offline map downloads are NOT implemented
/// (Maps phase), so without a connection the map shows its failure state and
/// the list below keeps working. Location is
/// read once when the screen opens (if already permitted) and again only
/// when the traveller taps "Check my location" — never in the background.
class DiscoveryMapScreen extends StatefulWidget {
  const DiscoveryMapScreen({super.key, required this.regionId, this.config = MissionConfig.standard});
  final String regionId;
  final MissionConfig config;

  @override
  State<DiscoveryMapScreen> createState() => _DiscoveryMapScreenState();
}

class _DiscoveryMapScreenState extends State<DiscoveryMapScreen> {
  final _store = MissionVisitStore.instance;
  LocationService get _location => GeolocatorLocationService.instance;
  late final OfflineRegion _region = MissionCatalog.region(widget.regionId)!;
  LocationFix? _fix;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded().ignore();
    unawaited(_locateIfPermitted());
  }

  Future<void> _locateIfPermitted() async {
    try {
      if (await _location.availability() == LocationAvailability.ready) await _locate();
    } catch (_) {
      // Location not available on this platform; points still show.
    }
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final fix = await _location.currentFix();
      if (!mounted) return;
      setState(() => _fix = fix);
    } on LocationUnavailable catch (e) {
      if (!mounted) return;
      final msg = switch (e.availability) {
        LocationAvailability.serviceDisabled => context.tr('Location services are off.', 'خدمات الموقع متوقفة.'),
        LocationAvailability.denied || LocationAvailability.deniedForever =>
          context.tr('Location permission is off for JordanSide.', 'إذن الموقع متوقف لتطبيق JordanSide.'),
        _ => context.tr('Couldn’t get a GPS fix. Try in open sky.', 'تعذّر تحديد الموقع. جرّب في مكان مكشوف.'),
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  double? _distanceTo(DiscoveryPoint p) =>
      _fix == null ? null : distanceMeters(_fix!.latitude, _fix!.longitude, p.latitude, p.longitude);

  void _openPoint(DiscoveryPoint p) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.js.surface,
      builder: (_) => PointSheet(
        point: p,
        fix: _fix,
        config: widget.config,
        onLocate: () async {
          Navigator.pop(context);
          await _locate();
          if (mounted) _openPoint(p);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final points = MissionCatalog.pointsIn(widget.regionId);
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(
        title: _region.name(context),
        trailing: IconButton(
          tooltip: context.tr('Check my location once', 'تحديد موقعي مرة واحدة'),
          onPressed: _locating ? null : _locate,
          icon: Icon(_locating ? Icons.more_horiz : Icons.my_location, color: c.textPrimary),
        ),
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final live = points.where((p) => _store.liveVisitForPoint(p.id) != null).length;
          final pending = points.where((p) {
            final v = _store.liveVisitForPoint(p.id);
            return v != null && v.verification != VerificationState.official;
          }).length;
          final sorted = [...points]
            ..sort((a, b) => (_distanceTo(a) ?? double.infinity).compareTo(_distanceTo(b) ?? double.infinity));
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              JsLabel(
                context.tr('$live of ${points.length} discovered · $pending pending',
                    '$live من ${points.length} مكتشفة · $pending بانتظار التحقق'),
                role: JsText.bodyM,
                color: c.textSecondary,
                align: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(JsRadius.xl),
                child: SizedBox(
                  height: 240,
                  child: JsMap(
                    initialCenter: points.isEmpty ? jordanCentre : LatLng(points.first.latitude, points.first.longitude),
                    initialZoom: 13,
                    me: _fix == null ? null : LatLng(_fix!.latitude, _fix!.longitude),
                    points: [
                      for (final p in points)
                        MapPoint(
                          id: p.id,
                          category: MapCategory.place,
                          position: LatLng(p.latitude, p.longitude),
                          titleEn: p.nameEn,
                          titleAr: p.nameAr,
                          subtitleEn: p.placeEn,
                          subtitleAr: p.placeAr,
                          stampId: p.stampId,
                        ),
                    ],
                    onSelect: (m) {
                      final p = MissionCatalog.point(m.id);
                      if (p != null) _openPoint(p);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),
              JsLabel(
                points.isEmpty
                    ? context.tr('No discovery points here yet', 'لا توجد نقاط استكشاف هنا بعد')
                    : context.tr('Discovery points', 'نقاط الاستكشاف'),
                role: JsText.h3,
              ),
              const SizedBox(height: 8),
              for (final p in sorted) _pointTile(context, p),
            ],
          );
        },
      ),
    );
  }

  Widget _pointTile(BuildContext context, DiscoveryPoint p) {
    final c = context.js;
    final d = _distanceTo(p);
    final visit = _store.liveVisitForPoint(p.id);
    final inRange = d != null && d <= widget.config.visitRadiusMeters;
    final dist = d == null ? null : formatDistance(d, arabic: context.isRtl);
    final String meta;
    if (visit != null) {
      final state = visit.verification == VerificationState.official
          ? context.tr('official stamp', 'ختم رسمي')
          : context.tr('pending verification', 'بانتظار التحقق');
      meta = dist == null ? state : '$dist · $state';
    } else if (dist == null) {
      meta = p.type.label(context);
    } else if (inRange) {
      meta = context.tr('$dist away · in range · ${p.type.label(context)}', 'على بُعد $dist · ضمن النطاق · ${p.type.label(context)}');
    } else {
      meta = context.tr('$dist away · ${p.type.label(context)}', 'على بُعد $dist · ${p.type.label(context)}');
    }
    return InkWell(
      borderRadius: BorderRadius.circular(JsRadius.lg),
      onTap: () => _openPoint(p),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          _MarkerPin(visit: visit, inRange: inRange, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              JsLabel(p.name(context), role: JsText.labelL),
              const SizedBox(height: 2),
              JsLabel(meta, role: JsText.bodyS, color: inRange && visit == null ? c.success : c.textSecondary),
            ]),
          ),
          JsForwardIcon(color: c.textTertiary),
        ]),
      ),
    );
  }
}

/// Status pin (Figma "Map/Discovery Marker"), used in the point list.
class _MarkerPin extends StatelessWidget {
  const _MarkerPin({required this.visit, required this.inRange, this.size = 40});
  final MissionVisit? visit;
  final bool inRange;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final (Color bg, Color fg, IconData icon) = switch (visit?.verification) {
      VerificationState.official => (c.primary, c.textOnBrand, Icons.verified),
      VerificationState.rejected => (c.dangerBg, c.danger, Icons.priority_high),
      null => inRange ? (JsColors.brass, JsColors.basalt, Icons.photo_camera) : (c.surface, c.textPrimary, Icons.place_outlined),
      _ => (JsColors.brass.withValues(alpha: 0.85), JsColors.basalt, Icons.schedule),
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: visit == null && !inRange ? c.borderStrong : c.surface, width: 2),
      ),
      child: Icon(icon, size: size * 0.48, color: fg),
    );
  }
}

/// Figma C1 (in range) / C2 (too far) — the point details sheet.
class PointSheet extends StatelessWidget {
  const PointSheet({
    super.key,
    required this.point,
    required this.fix,
    required this.config,
    required this.onLocate,
    this.onShowWay,
  });

  final DiscoveryPoint point;
  final LocationFix? fix;
  final MissionConfig config;
  final VoidCallback onLocate;
  /// Centres the map on the route. Null while maps are deferred.
  final VoidCallback? onShowWay;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = MissionVisitStore.instance;
    final visit = store.liveVisitForPoint(point.id);
    final check = fix == null ? null : LocationValidator(config).check(fix!, point);
    final radius = config.visitRadiusMeters.round();
    final maxAcc = config.maxAccuracyMeters.round();
    final dist = check == null ? null : formatDistance(check.distanceMeters, arabic: context.isRtl);
    final tooFar = check is TooFar;

    Widget req(IconData icon, String text, {bool? ok}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(
              ok == null ? icon : (ok ? Icons.check_circle : Icons.cancel_outlined),
              size: 20,
              color: ok == null ? c.textSecondary : (ok ? c.success : c.danger),
            ),
            const SizedBox(width: 10),
            Expanded(child: JsLabel(text, role: JsText.bodyM)),
          ]),
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: JsLabel(point.name(context), role: JsText.h2)),
            MissionTypeChip(point.type),
          ]),
          const SizedBox(height: 4),
          JsLabel(point.place(context), role: JsText.bodyS, color: c.textSecondary),
          const SizedBox(height: 10),
          JsLabel(point.description(context), role: JsText.bodyM),
          const SizedBox(height: 16),
          if (visit != null) ...[
            MissionCard(
              color: c.oliveTint,
              child: Row(children: [
                MissionBadge(badgeForVisit(visit)),
                const SizedBox(width: 10),
                Expanded(
                  child: JsLabel(
                    visit.verification == VerificationState.official
                        ? context.tr('This stamp is official in your passport.', 'هذا الختم رسمي في جوازك.')
                        : context.tr('Captured ${shortDateTime(context, visit.capturedAt)}. Waiting for verification.',
                            'التُقطت ${shortDateTime(context, visit.capturedAt)}. بانتظار التحقق.'),
                    role: JsText.bodyS,
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(context);
                  pushMission(context, MissionVisitScreen(visitId: visit.visitId));
                },
                child: Text(context.tr('View this visit', 'عرض هذه الزيارة')),
              ),
            ),
          ] else ...[
            JsLabel(context.tr('TO COLLECT THIS STAMP', 'لجمع هذا الختم'), role: JsText.caps, color: c.textSecondary),
            const SizedBox(height: 6),
            req(
              Icons.place_outlined,
              dist == null
                  ? context.tr('Within $radius m · location not checked yet', 'ضمن $radius م · لم يُحدَّد موقعك بعد')
                  : context.tr('Within $radius m · you are $dist away', 'ضمن $radius م · أنت على بُعد $dist'),
              ok: check == null || check is StaleFix ? null : !tooFar,
            ),
            req(
              Icons.gps_fixed,
              check == null
                  ? context.tr('GPS accuracy ±$maxAcc m or better', 'دقة الموقع ±$maxAcc م أو أفضل')
                  : context.tr('GPS accuracy ±${check.accuracyMeters.round()} m (needs ±$maxAcc m or better)',
                      'دقة الموقع ±${check.accuracyMeters.round()} م (المطلوب ±$maxAcc م أو أفضل)'),
              ok: check == null ? null : check.accuracyMeters <= config.maxAccuracyMeters,
            ),
            req(Icons.photo_camera_outlined,
                context.tr('Take a new photo in JordanSide — no gallery uploads', 'التقط صورة جديدة داخل JordanSide — دون رفع من المعرض')),
            const SizedBox(height: 16),
            if (tooFar) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: null,
                  child: Text(context.tr('Get within $radius m to capture', 'اقترب إلى $radius م للالتقاط')),
                ),
              ),
              if (onShowWay != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onShowWay,
                  icon: const Icon(Icons.directions_walk),
                  label: Text(context.tr('Show the way on the map', 'أظهر الطريق على الخريطة')),
                ),
              ),
              ],
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    pushMission(context, MissionCameraScreen(pointId: point.id, config: config));
                  },
                  icon: const Icon(Icons.photo_camera),
                  label: Text(context.tr('Capture Your Moment', 'التقط لحظتك')),
                ),
              ),
              if (fix == null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: onLocate,
                    icon: const Icon(Icons.my_location),
                    label: Text(context.tr('Check my distance', 'تحقّق من المسافة')),
                  ),
                ),
              ],
            ],
          ],
        ]),
      ),
    );
  }
}
