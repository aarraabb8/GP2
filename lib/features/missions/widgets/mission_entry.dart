import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../models/mission_visit.dart';
import '../screens/offline_maps_screen.dart';
import '../services/mission_visit_store.dart';
import '../services/offline_map_store.dart';
import 'mission_widgets.dart';

/// "1 map ready · 2 visits waiting to sync".
String missionsSummary(BuildContext context) {
  final maps = OfflineMapStore.instance.installed.length;
  final waiting = MissionVisitStore.instance.visits.where((v) => !v.isFinal && v.verification != VerificationState.review).length;
  final m = maps == 1 ? context.tr('1 map ready', 'خريطة واحدة جاهزة') : context.tr('$maps maps ready', '$maps خرائط جاهزة');
  if (waiting == 0) return m;
  final w = waiting == 1
      ? context.tr('1 visit waiting to sync', 'زيارة واحدة بانتظار المزامنة')
      : context.tr('$waiting visits waiting to sync', '$waiting زيارات بانتظار المزامنة');
  return '$m · $w';
}

/// Figma X1: the Explore entry card for offline maps & missions.
class MissionsEntryCard extends StatefulWidget {
  const MissionsEntryCard({super.key});

  @override
  State<MissionsEntryCard> createState() => _MissionsEntryCardState();
}

class _MissionsEntryCardState extends State<MissionsEntryCard> {
  @override
  void initState() {
    super.initState();
    // Best effort: the card still renders if storage isn't available yet.
    OfflineMapStore.instance.ensureLoaded().ignore();
    MissionVisitStore.instance.ensureLoaded().ignore();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return ListenableBuilder(
      listenable: Listenable.merge([OfflineMapStore.instance, MissionVisitStore.instance]),
      builder: (context, _) => Material(
        color: c.primary,
        borderRadius: BorderRadius.circular(JsRadius.xl),
        child: InkWell(
          borderRadius: BorderRadius.circular(JsRadius.xl),
          onTap: () => pushMission(context, const OfflineMapsScreen()),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: JsColors.brass.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(JsRadius.lg)),
                child: const Icon(Icons.download_for_offline_outlined, color: JsColors.brass),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(context.tr('Offline maps & missions', 'الخرائط دون إنترنت والمهام'), role: JsText.title, color: c.textOnBrand),
                  const SizedBox(height: 2),
                  JsLabel(missionsSummary(context), role: JsText.bodyS, color: c.textOnBrand.withValues(alpha: 0.8)),
                ]),
              ),
              Icon(context.isRtl ? Icons.chevron_left : Icons.chevron_right, color: c.textOnBrand),
            ]),
          ),
        ),
      ),
    );
  }
}
