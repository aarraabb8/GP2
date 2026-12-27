import 'package:flutter/material.dart';

import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../passport/data/passport_catalog.dart';
import '../../passport/screens/passport_detail_screens.dart';
import '../../passport/widgets/passport_widgets.dart';
import '../data/mission_catalog.dart';
import '../models/mission_visit.dart';
import '../services/mission_visit_store.dart';
import '../widgets/mission_widgets.dart';

/// Opens a stamp in the Passport tab (or pushes it when outside the shell).
void openStampInPassport(BuildContext context, String stampId) {
  final shell = RootShellScope.maybeOf(context);
  if (shell != null) {
    RootShell.openStamp(context, stampId);
  } else {
    pushMission(context, StampDetailScreen(stampId: stampId));
  }
}

/// Figma F1: the provisional ("Pending verification") stamp, shown right
/// after a capture is saved — online or offline.
class ProvisionalStampScreen extends StatelessWidget {
  const ProvisionalStampScreen({super.key, required this.visitId});
  final String visitId;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = MissionVisitStore.instance;
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final v = store.byId(visitId);
            if (v == null) return const SizedBox.shrink();
            final stamp = PassportCatalog.stamp(v.stampId)!;
            final point = MissionCatalog.point(v.pointId)!;
            final region = PassportCatalog.region(v.regionId);
            final official = v.stampStatus == MissionStampStatus.official;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                Center(
                  child: PassportStampView(stamp: stamp, mission: v.stampStatus, tilt: false),
                ),
                const SizedBox(height: 20),
                JsLabel(
                  context.tr('Your discovery has been recorded!', 'تم تسجيل اكتشافك!'),
                  role: JsText.h2,
                  align: TextAlign.center,
                ),
                const SizedBox(height: 8),
                JsLabel(
                  official
                      ? context.tr('Checked. The stamp is in your passport.', 'تم التحقق. الختم صار في جوازك.')
                      : context.tr(
                    'Your stamp is waiting for online verification. It’s already in your passport as Pending.',
                    'ختمك بانتظار التحقق عبر الإنترنت، وهو في جوازك الآن بحالة «بانتظار التحقق».',
                  ),
                  role: JsText.bodyM,
                  color: c.textSecondary,
                  align: TextAlign.center,
                ),
                const SizedBox(height: 18),
                MissionCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(children: [
                    InfoRow(icon: Icons.map_outlined, label: context.tr('Destination', 'الوجهة'), value: region.name(context)),
                    Divider(height: 1, color: c.border),
                    InfoRow(icon: Icons.place_outlined, label: context.tr('Discovery point', 'نقطة الاستكشاف'), value: point.name(context)),
                    Divider(height: 1, color: c.border),
                    InfoRow(
                      icon: Icons.event_outlined,
                      label: context.tr('Captured', 'وقت الالتقاط'),
                      value: captureDateTime(context, v.capturedAt, weekday: false),
                    ),
                    Divider(height: 1, color: c.border),
                    InfoRow(
                      icon: Icons.verified_outlined,
                      label: context.tr('Status', 'الحالة'),
                      value: official
                          ? context.tr('Verified', 'تم التحقق')
                          : v.upload == UploadState.uploaded
                          ? context.tr('Uploaded · verification in progress', 'تم الرفع · جارٍ التحقق')
                          : context.tr('Saved on this phone · uploads when online', 'محفوظة على هذا الهاتف · تُرفع عند الاتصال'),
                      trailing: MissionBadge(badgeForVisit(v)),
                    ),
                  ]),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () {
                    final nav = Navigator.of(context);
                    openStampInPassport(context, v.stampId);
                    if (RootShellScope.maybeOf(context) != null) nav.pop();
                  },
                  icon: const Icon(Icons.menu_book_outlined),
                  label: Text(context.tr('View in my passport', 'عرض في جوازي')),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.tr('Continue exploring', 'تابع الاستكشاف')),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
