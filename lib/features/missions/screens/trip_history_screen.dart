import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../passport/data/passport_catalog.dart';
import '../../trips/data/trip_plan_store.dart';
import '../data/mission_catalog.dart';
import '../models/mission_visit.dart';
import '../services/mission_visit_store.dart';
import '../widgets/mission_widgets.dart';
import 'mission_visit_screen.dart';

/// Figma I1: the owner's private Trip History of mission photos.
///
/// This is the ONLY place mission photos are listed. They are never shown
/// on profiles, feeds, other accounts or destination galleries, and there is
/// no share action.
class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({super.key, this.tripId});

  /// Show one trip only; null shows every mission photo grouped by trip.
  final String? tripId;

  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  final store = MissionVisitStore.instance;

  @override
  void initState() {
    super.initState();
    unawaited(store.ensureLoaded());
    unawaited(TripPlanStore.instance.ensureLoaded());
  }

  String _dateRange(BuildContext context, List<MissionVisit> visits) {
    final days = visits.map((v) => v.capturedAt.toLocal()).toList()..sort();
    final a = days.first, b = days.last;
    const en = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const ar = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    final m = context.isRtl ? ar : en;
    if (a.month == b.month && a.year == b.year) {
      return a.day == b.day ? '${a.day} ${m[a.month - 1]} ${a.year}' : '${a.day}–${b.day} ${m[b.month - 1]} ${b.year}';
    }
    return '${a.day} ${m[a.month - 1]} – ${b.day} ${m[b.month - 1]} ${b.year}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      body: ListenableBuilder(
        listenable: Listenable.merge([store, TripPlanStore.instance]),
        builder: (context, _) {
          var visits = store.visits;
          if (widget.tripId != null) visits = visits.where((v) => v.tripId == widget.tripId).toList();

          // Group by trip plan, falling back to the destination.
          final groups = <String, List<MissionVisit>>{};
          for (final v in visits) {
            groups.putIfAbsent(v.tripId ?? 'region:${v.regionId}', () => []).add(v);
          }
          String groupTitle(String key) {
            if (key.startsWith('region:')) {
              final id = key.substring(7);
              return PassportCatalog.regions.any((r) => r.id == id) ? PassportCatalog.region(id).name(context) : id;
            }
            return TripPlanStore.instance.byId(key)?.title ?? context.tr('Trip', 'رحلة');
          }

          final title = widget.tripId == null
              ? context.tr('Trip history', 'سجل الرحلات')
              : groupTitle(widget.tripId!);
          return CustomScrollView(slivers: [
            SliverToBoxAdapter(child: JsTopBar(title: title)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              sliver: SliverToBoxAdapter(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (visits.isNotEmpty)
                    JsLabel(
                      context.tr('${_dateRange(context, visits)} · Trip history', '${_dateRange(context, visits)} · سجل الرحلة'),
                      role: JsText.bodyM,
                      color: c.textSecondary,
                      align: TextAlign.center,
                    ),
                  const SizedBox(height: 12),
                  PrivacyNote(context.tr(
                    'Only you can see these photos. They are never shown on profiles, feeds or destination galleries.',
                    'هذه الصور مرئية لك وحدك، ولا تظهر أبداً في الملفات الشخصية أو الصفحات العامة أو معارض الوجهات.',
                  )),
                  if (visits.isEmpty) ...[
                    const SizedBox(height: 40),
                    Icon(Icons.photo_camera_back_outlined, size: 40, color: c.textTertiary),
                    const SizedBox(height: 12),
                    JsLabel(
                      context.tr('Mission photos you capture at discovery points will appear here.',
                          'ستظهر هنا صور المهام التي تلتقطها عند نقاط الاستكشاف.'),
                      role: JsText.bodyM,
                      color: c.textSecondary,
                      align: TextAlign.center,
                    ),
                  ],
                ]),
              ),
            ),
            for (final e in groups.entries) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: JsLabel(
                    widget.tripId == null
                        ? '${groupTitle(e.key)} · ${context.tr('Mission photos', 'صور المهام')} · ${e.value.length}'
                        : context.tr('Mission photos · ${e.value.length}', 'صور المهام · ${e.value.length}'),
                    role: JsText.h3,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _PhotoTile(visit: e.value[i]),
                    childCount: e.value.length,
                  ),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ]);
        },
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.visit});
  final MissionVisit visit;

  @override
  Widget build(BuildContext context) {
    final point = MissionCatalog.point(visit.pointId);
    final name = point?.name(context) ?? visit.pointId;
    return Semantics(
      button: true,
      label: '$name, ${shortDateTime(context, visit.capturedAt)}',
      child: InkWell(
        borderRadius: BorderRadius.circular(JsRadius.lg),
        onTap: () => pushMission(context, MissionVisitScreen(visitId: visit.visitId)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(JsRadius.lg),
              child: Stack(fit: StackFit.expand, children: [
                MissionPhoto(visit: visit),
                PositionedDirectional(top: 8, start: 8, child: MissionBadge(badgeForVisit(visit))),
              ]),
            ),
          ),
          const SizedBox(height: 6),
          JsLabel(name, role: JsText.labelL, maxLines: 1),
          JsLabel(shortDateTime(context, visit.capturedAt), role: JsText.bodyS, color: context.js.textSecondary),
        ]),
      ),
    );
  }
}
