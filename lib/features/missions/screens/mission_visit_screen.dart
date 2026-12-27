import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../passport/data/passport_catalog.dart';
import '../../passport/widgets/passport_widgets.dart';
import '../data/mission_catalog.dart';
import '../models/mission_visit.dart';
import '../services/mission_sync_service.dart';
import '../services/mission_visit_store.dart';
import '../widgets/mission_widgets.dart';
import 'mission_camera_screen.dart';
import 'provisional_stamp_screen.dart';
import 'trip_history_screen.dart';

/// One visit, in whichever state the server has put it:
/// pending / under review → Figma I2, official → G1, rejected → H1.
class MissionVisitScreen extends StatelessWidget {
  const MissionVisitScreen({super.key, required this.visitId});
  final String visitId;

  @override
  Widget build(BuildContext context) {
    final store = MissionVisitStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final v = store.byId(visitId);
        if (v == null) {
          return Scaffold(
            appBar: JsTopBar(title: context.tr('Visit', 'الزيارة')),
            body: Center(child: JsLabel(context.tr('This visit was removed.', 'حُذفت هذه الزيارة.'))),
          );
        }
        return switch (v.verification) {
          VerificationState.official => _OfficialView(visit: v),
          VerificationState.rejected => _RejectedView(visit: v),
          _ => _PendingView(visit: v),
        };
      },
    );
  }
}

String _syncText(BuildContext context, MissionVisit v) {
  final progress = MissionVisitStore.instance.progressOf(v.visitId);
  return switch (v.upload) {
    UploadState.waiting => context.tr('Saved on this phone · waiting to upload', 'محفوظة على هذا الهاتف · بانتظار الرفع'),
    UploadState.uploading => context.tr('Uploading · ${((progress ?? 0) * 100).round()}%', 'جارٍ الرفع · ${((progress ?? 0) * 100).round()}٪'),
    UploadState.failed => context.tr('Upload failed · will retry automatically', 'فشل الرفع · ستُعاد المحاولة تلقائياً'),
    UploadState.uploaded => v.verification == VerificationState.review
        ? context.tr('Uploaded ${clockTime(v.uploadedAt ?? v.capturedAt)} · under manual review',
            'رُفعت ${clockTime(v.uploadedAt ?? v.capturedAt)} · قيد المراجعة اليدوية')
        : context.tr('Uploaded ${clockTime(v.uploadedAt ?? v.capturedAt)} · verification in progress',
            'رُفعت ${clockTime(v.uploadedAt ?? v.capturedAt)} · جارٍ التحقق'),
  };
}

Future<void> _confirmDelete(BuildContext context, MissionVisit v) async {
  final submitted = v.verification != VerificationState.notSubmitted || v.upload == UploadState.uploaded;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: Text(ctx.tr('Delete this photo?', 'حذف هذه الصورة؟')),
      content: Text(submitted
          ? ctx.tr(
              'The copy on this phone is deleted. The private copy JordanSide received for verification stays in your account, and a verified stamp stays in your passport.',
              'تُحذف النسخة الموجودة على هذا الهاتف. تبقى النسخة الخاصة التي استلمها JordanSide للتحقق في حسابك، ويبقى الختم الموثَّق في جوازك.')
          : ctx.tr(
              'This visit hasn’t been uploaded yet, so deleting the photo also removes its pending stamp.',
              'لم تُرفع هذه الزيارة بعد، لذا يؤدي حذف الصورة إلى حذف ختمها المؤقت أيضاً.')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Cancel', 'إلغاء'))),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Delete', 'حذف'))),
      ],
    ),
  );
  if (ok != true) return;
  await MissionVisitStore.instance.deleteLocalPhoto(v);
  if (!submitted && context.mounted) Navigator.pop(context);
}

/// Figma I2: private photo detail (pending or under review).
class _PendingView extends StatelessWidget {
  const _PendingView({required this.visit});
  final MissionVisit visit;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final v = visit;
    final point = MissionCatalog.point(v.pointId);
    final region = PassportCatalog.region(v.regionId);
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: point?.name(context) ?? ''),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          JsLabel(context.tr('${region.nameEn} · mission photo', '${region.nameAr} · صورة مهمة'),
              role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(JsRadius.xl),
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: Stack(fit: StackFit.expand, children: [
                MissionPhoto(visit: v),
                const PositionedDirectional(top: 10, start: 10, child: MissionBadge(BadgeKind.private)),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          MissionCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(children: [
              InfoRow(icon: Icons.event_outlined, label: context.tr('Captured', 'وقت الالتقاط'), value: captureDateTime(context, v.capturedAt)),
              Divider(height: 1, color: c.border),
              InfoRow(
                icon: Icons.approval_outlined,
                label: context.tr('Stamp', 'الختم'),
                value: v.verification == VerificationState.review
                    ? context.tr('Pending · under review', 'بانتظار التحقق · قيد المراجعة')
                    : context.tr('Pending verification', 'بانتظار التحقق'),
                trailing: MissionBadge(badgeForVisit(v)),
              ),
              Divider(height: 1, color: c.border),
              InfoRow(
                icon: Icons.sync,
                label: context.tr('Sync', 'المزامنة'),
                value: _syncText(context, v),
                valueColor: v.upload == UploadState.failed ? c.danger : null,
              ),
              Divider(height: 1, color: c.border),
              InfoRow(
                icon: Icons.place_outlined,
                label: context.tr('Location', 'الموقع'),
                value: context.tr('Recorded at capture · used only for verification', 'سُجّل عند الالتقاط · يُستخدم للتحقق فقط'),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          if (v.upload == UploadState.failed) ...[
            ElevatedButton.icon(
              onPressed: () => MissionSyncService.instance.syncNow(force: true),
              icon: const Icon(Icons.refresh),
              label: Text(context.tr('Retry upload', 'إعادة الرفع')),
            ),
            const SizedBox(height: 12),
          ],
          PrivacyNote(context.tr(
            'No sharing button by design. You can delete the photo; a verified stamp stays in your passport.',
            'لا يوجد زر مشاركة عن قصد. يمكنك حذف الصورة؛ ويبقى الختم الموثَّق في جوازك.',
          )),
          const SizedBox(height: 12),
          if (!v.localPhotoRemoved)
            TextButton.icon(
              onPressed: v.upload == UploadState.uploading ? null : () => _confirmDelete(context, v),
              icon: Icon(Icons.delete_outline, color: c.danger),
              label: Text(context.tr('Delete photo', 'حذف الصورة'), style: TextStyle(color: c.danger)),
            ),
        ],
      ),
    );
  }
}

/// Figma G1: verified, official stamp. The brass edge settles into the ink
/// frame once (400 ms); with reduced motion it is shown instantly.
class _OfficialView extends StatelessWidget {
  const _OfficialView({required this.visit});
  final MissionVisit visit;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final v = visit;
    final stamp = PassportCatalog.stamp(v.stampId)!;
    final point = MissionCatalog.point(v.pointId);
    final region = PassportCatalog.region(v.regionId);
    final points = MissionCatalog.pointsIn(v.regionId);
    final store = MissionVisitStore.instance;
    final discovered = points.where((p) => store.liveVisitForPoint(p.id) != null).length;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: point?.name(context) ?? stamp.name(context)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          JsLabel(region.name(context), role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
          const SizedBox(height: 16),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: reduce ? 1 : 0, end: 1),
              duration: reduce ? Duration.zero : const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: JsColors.brass.withValues(alpha: 0.35 * (1 - t)), blurRadius: 40, spreadRadius: 10)],
                ),
                child: Transform.scale(scale: 1.06 - 0.06 * t, child: child),
              ),
              child: PassportStampView(stamp: stamp, mission: MissionStampStatus.official),
            ),
          ),
          const SizedBox(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.verified, color: c.success),
            const SizedBox(width: 6),
            Flexible(child: JsLabel(context.tr('Verified — it’s official', 'تم التحقق — الختم رسمي'), role: JsText.h2)),
          ]),
          const SizedBox(height: 16),
          MissionCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(children: [
              InfoRow(icon: Icons.event_outlined, label: context.tr('Visit date', 'تاريخ الزيارة'), value: captureDateTime(context, v.capturedAt)),
              Divider(height: 1, color: c.border),
              InfoRow(
                icon: Icons.verified_outlined,
                label: context.tr('Verified', 'تم التحقق'),
                value: context.tr('${captureDateTime(context, v.verifiedAt ?? v.capturedAt, weekday: false)} · photo + location checked',
                    '${captureDateTime(context, v.verifiedAt ?? v.capturedAt, weekday: false)} · تم فحص الصورة والموقع'),
              ),
              Divider(height: 1, color: c.border),
              InfoRow(
                icon: Icons.map_outlined,
                label: context.tr('Destination', 'الوجهة'),
                value: context.tr('${region.nameEn} · $discovered of ${points.length} discovered',
                    '${region.nameAr} · $discovered من ${points.length} مكتشفة'),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(JsRadius.lg),
            child: SizedBox(height: 120, child: MissionPhoto(visit: v)),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () => openStampInPassport(context, v.stampId),
            icon: const Icon(Icons.menu_book_outlined),
            label: Text(context.tr('See it in my passport', 'شاهده في جوازي')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => pushMission(context, TripHistoryScreen(tripId: v.tripId)),
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(context.tr('Open trip history', 'فتح سجل الرحلة')),
          ),
        ],
      ),
    );
  }
}

/// Figma H1: the server could not verify the visit.
class _RejectedView extends StatelessWidget {
  const _RejectedView({required this.visit});
  final MissionVisit visit;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final v = visit;
    final stamp = PassportCatalog.stamp(v.stampId)!;
    final point = MissionCatalog.point(v.pointId);
    final region = PassportCatalog.region(v.regionId);
    final name = point?.name(context) ?? stamp.name(context);
    final explanation = v.reason == 'too_far'
        ? context.tr(
            'Your photo was received, but the location recorded with it was ${(v.distanceMeters / 1000).toStringAsFixed(1)} km from the $name — outside the 150 m area. The stamp stays unofficial.',
            'استُلمت صورتك، لكن الموقع المسجّل معها كان على بُعد ${(v.distanceMeters / 1000).toStringAsFixed(1)} كم من $name — خارج نطاق 150 م. يبقى الختم غير رسمي.')
        : context.tr(
            'Your photo was received, but the visit couldn’t be confirmed (${reasonText(context, v.reason)}). The stamp stays unofficial.',
            'استُلمت صورتك، لكن تعذّر تأكيد الزيارة (${reasonText(context, v.reason)}). يبقى الختم غير رسمي.');
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: name),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          JsLabel(region.name(context), role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(color: c.dangerBg, borderRadius: BorderRadius.circular(JsRadius.xl)),
            child: Center(child: PassportStampView(stamp: stamp, mission: MissionStampStatus.rejected, tilt: false)),
          ),
          const SizedBox(height: 14),
          const Align(alignment: AlignmentDirectional.centerStart, child: MissionBadge(BadgeKind.rejected)),
          const SizedBox(height: 8),
          JsLabel(context.tr('We couldn’t verify this visit', 'لم نتمكن من التحقق من هذه الزيارة'), role: JsText.h2),
          const SizedBox(height: 8),
          JsLabel(explanation, role: JsText.bodyM, color: c.textSecondary),
          const SizedBox(height: 14),
          MissionCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(children: [
              InfoRow(
                icon: Icons.cloud_done_outlined,
                label: context.tr('Upload', 'الرفع'),
                value: context.tr('Received ${shortDateTime(context, v.uploadedAt ?? v.capturedAt)}', 'استُلمت ${shortDateTime(context, v.uploadedAt ?? v.capturedAt)}'),
              ),
              Divider(height: 1, color: c.border),
              InfoRow(
                icon: Icons.gpp_maybe_outlined,
                label: context.tr('Verification', 'التحقق'),
                value: context.tr('Rejected · ${reasonText(context, v.reason)}', 'مرفوض · ${reasonText(context, v.reason)}'),
                valueColor: c.danger,
              ),
              Divider(height: 1, color: c.border),
              InfoRow(
                icon: Icons.lock_outline,
                label: context.tr('Your photo', 'صورتك'),
                value: context.tr('Still private in your Trip History', 'ما زالت خاصة في سجل رحلاتك'),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          MissionCard(
            color: c.oliveTint,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              JsLabel(context.tr('What you can do', 'ما يمكنك فعله'), role: JsText.title),
              const SizedBox(height: 6),
              JsLabel(
                context.tr(
                  'Capture again when you’re at the point. If you were there and GPS was wrong (it happens in canyons), contact support with the date — we’ll review it.',
                  'التقط من جديد عندما تكون عند النقطة. إن كنت هناك وأخطأ GPS (يحدث ذلك في الأودية)، تواصل مع الدعم مع ذكر التاريخ — وسنراجع الزيارة.',
                ),
                role: JsText.bodyM,
              ),
            ]),
          ),
          const SizedBox(height: 18),
          if (point != null)
            ElevatedButton.icon(
              onPressed: () => pushMission(context, MissionCameraScreen(pointId: point.id)),
              icon: const Icon(Icons.photo_camera),
              label: Text(context.tr('Capture again on site', 'التقط مجدداً في الموقع')),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _contactSupport(context, v),
            icon: const Icon(Icons.support_agent),
            label: Text(context.tr('Contact support', 'تواصل مع الدعم')),
          ),
        ],
      ),
    );
  }

  Future<void> _contactSupport(BuildContext context, MissionVisit v) {
    final ref = 'Visit ${v.visitId} · ${captureDateTime(context, v.capturedAt)}';
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ctx.tr('Contact support', 'تواصل مع الدعم')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ctx.tr('Send this reference to JordanSide support so we can review the visit:',
              'أرسل هذا المرجع إلى دعم JordanSide لنراجع الزيارة:')),
          const SizedBox(height: 10),
          SelectableText(ref, style: JsType.of(ctx, JsText.bodyS)),
        ]),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: ref));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(ctx.tr('Copy reference', 'نسخ المرجع')),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('Close', 'إغلاق'))),
        ],
      ),
    );
  }
}
