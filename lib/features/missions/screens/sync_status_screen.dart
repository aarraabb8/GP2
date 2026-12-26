import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../data/mission_catalog.dart';
import '../models/mission_visit.dart';
import '../services/mission_sync_service.dart';
import '../services/mission_visit_store.dart';
import '../widgets/mission_widgets.dart';
import 'mission_visit_screen.dart';

/// Figma J1 (online, syncing) / J2 (offline): upload and verification queue.
class SyncStatusScreen extends StatefulWidget {
  const SyncStatusScreen({super.key});

  @override
  State<SyncStatusScreen> createState() => _SyncStatusScreenState();
}

class _SyncStatusScreenState extends State<SyncStatusScreen> {
  final sync = MissionSyncService.instance;
  final store = MissionVisitStore.instance;

  @override
  void initState() {
    super.initState();
    unawaited(sync.start());
    unawaited(store.ensureLoaded());
  }

  Future<void> _syncNow() async {
    final messenger = ScaffoldMessenger.of(context);
    await sync.syncNow(force: true);
    if (!mounted) return;
    final waiting = store.visits.where((v) => v.upload != UploadState.uploaded).length;
    messenger.showSnackBar(SnackBar(
      content: Text(waiting == 0
          ? context.tr('Nothing is waiting to be uploaded.', 'ما في شي بانتظار الرفع.')
          : context.tr('Still waiting to upload: $waiting', 'ما زال بانتظار الرفع: $waiting')),
    ));
  }

  String _lastSynced(BuildContext context) {
    final t = sync.lastSyncedAt;
    if (t == null) return context.tr('Not synced yet', 'لم تتم المزامنة بعد');
    final now = DateTime.now();
    final today = t.year == now.year && t.month == now.month && t.day == now.day;
    final hm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return today
        ? context.tr('Last synced today, $hm', 'آخر مزامنة اليوم، $hm')
        : context.tr('Last synced ${shortDateTime(context, t.toUtc())}', 'آخر مزامنة ${shortDateTime(context, t.toUtc())}');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Offline & sync', 'دون اتصال والمزامنة')),
      body: ListenableBuilder(
        listenable: Listenable.merge([sync, store]),
        builder: (context, _) {
          final visits = store.visits;
          final uploadQueue = visits.where((v) => v.upload != UploadState.uploaded).toList();
          final verifyQueue = visits.where((v) => v.upload == UploadState.uploaded).toList();
          final uploading = visits.where((v) => v.upload == UploadState.uploading || v.upload == UploadState.waiting).length;
          final verifying = visits
              .where((v) => v.verification == VerificationState.verifying || v.verification == VerificationState.review)
              .length;
          final attention = visits.where((v) => v.needsAttention).length;
          final online = sync.isOnline;
          final subtitle = !online
              ? _lastSynced(context)
              : sync.isSyncing
                  ? context.tr('Syncing now…', 'جارٍ المزامنة…')
                  : _lastSynced(context);

          return RefreshIndicator(
            onRefresh: () => sync.syncNow(force: true),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                JsLabel(subtitle, role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
                const SizedBox(height: 14),
                if (!online) ...[
                  MissionCard(
                    color: c.surfaceAlt,
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.cloud_off_outlined, color: c.textSecondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          JsLabel(context.tr('You’re offline', 'أنت غير متصل'), role: JsText.title),
                          const SizedBox(height: 4),
                          JsLabel(
                            context.tr(
                              '${uploadQueue.length} visits are saved safely on this phone. They’ll upload and be verified automatically when you’re back online.',
                              '${uploadQueue.length} زيارات محفوظة بأمان على هذا الهاتف. ستُرفع ويُتحقَّق منها تلقائياً عند عودة الاتصال.',
                            ),
                            role: JsText.bodyS,
                          ),
                        ]),
                      ),
                    ]),
                  ),
                ] else ...[
                  Row(children: [
                    _Count(value: uploading, label: context.tr('Uploading', 'جارٍ الرفع')),
                    const SizedBox(width: 10),
                    _Count(value: verifying, label: context.tr('Verifying', 'جارٍ التحقق')),
                    const SizedBox(width: 10),
                    _Count(value: attention, label: context.tr('Needs attention', 'يحتاج انتباهك'), danger: attention > 0),
                  ]),
                ],
                if (sync.blockedReason != null) ...[
                  const SizedBox(height: 12),
                  MissionCard(
                    color: c.warningBg,
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.info_outline, color: c.warning),
                      const SizedBox(width: 10),
                      Expanded(child: JsLabel(blockedText(context, sync.blockedReason!), role: JsText.bodyS)),
                    ]),
                  ),
                ],
                const SizedBox(height: 20),
                JsLabel(
                  online ? context.tr('1 · Upload', '1 · الرفع') : context.tr('Waiting to upload', 'بانتظار الرفع'),
                  role: JsText.h3,
                ),
                const SizedBox(height: 10),
                if (uploadQueue.isEmpty)
                  JsLabel(context.tr('Nothing waiting to upload.', 'لا شيء بانتظار الرفع.'), role: JsText.bodyS, color: c.textSecondary),
                for (final v in uploadQueue) _QueueItem(visit: v),
                if (online) ...[
                  const SizedBox(height: 20),
                  JsLabel(context.tr('2 · Verification', '2 · التحقق'), role: JsText.h3),
                  const SizedBox(height: 10),
                  if (verifyQueue.isEmpty)
                    JsLabel(context.tr('Nothing uploaded yet.', 'لم يُرفع شيء بعد.'), role: JsText.bodyS, color: c.textSecondary),
                  for (final v in verifyQueue) _QueueItem(visit: v),
                  const SizedBox(height: 12),
                  JsLabel(
                    context.tr(
                      'A finished upload doesn’t make a stamp official — verification is a separate step that only JordanSide’s server can complete.',
                      'اكتمال الرفع لا يجعل الختم رسمياً — التحقق خطوة منفصلة لا يُنجزها إلا خادم JordanSide.',
                    ),
                    role: JsText.bodyS,
                    color: c.textSecondary,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: sync.isSyncing ? null : _syncNow,
                    icon: const Icon(Icons.refresh),
                    label: Text(attention > 0
                        ? context.tr('Retry failed uploads', 'إعادة رفع ما فشل')
                        : context.tr('Sync now', 'زامن الآن')),
                  ),
                ] else ...[
                  const SizedBox(height: 20),
                  JsLabel(context.tr('HOW IT WORKS', 'كيف يعمل'), role: JsText.caps, color: c.textSecondary),
                  const SizedBox(height: 10),
                  _Step(n: 1, text: context.tr('Upload — your photo and visit details go to your private account.', 'الرفع — تُرسل صورتك وتفاصيل الزيارة إلى حسابك الخاص.')),
                  _Step(n: 2, text: context.tr('Verify — JordanSide checks the place, time and location.', 'التحقق — يفحص JordanSide المكان والوقت والموقع.')),
                  _Step(n: 3, text: context.tr('Official — the stamp in your passport turns official.', 'رسمي — يصبح الختم في جوازك رسمياً.')),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.value, required this.label, this.danger = false});
  final int value;
  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Expanded(
      child: MissionCard(
        padding: const EdgeInsets.all(12),
        borderColor: danger ? c.danger.withValues(alpha: 0.5) : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          JsLabel('$value', role: JsText.h2, color: danger ? c.danger : null),
          JsLabel(label, role: JsText.bodyS, color: c.textSecondary, maxLines: 1),
        ]),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.text});
  final int n;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.oliveTint, shape: BoxShape.circle),
          child: JsLabel('$n', role: JsText.labelM, color: c.textBrand),
        ),
        const SizedBox(width: 10),
        Expanded(child: JsLabel(text, role: JsText.bodyM)),
      ]),
    );
  }
}

/// Figma "Sync/Queue Item".
class _QueueItem extends StatelessWidget {
  const _QueueItem({required this.visit});
  final MissionVisit visit;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final v = visit;
    final point = MissionCatalog.point(v.pointId);
    final progress = MissionVisitStore.instance.progressOf(v.visitId);
    final (BadgeKind badge, String meta, Color? metaColor) = switch ((v.upload, v.verification)) {
      (UploadState.uploading, _) => (
          BadgeKind.uploading,
          context.tr('Uploading photo · ${((progress ?? 0) * 100).round()}% of ${sizeLabel(context, v.photoBytes)}',
              'جارٍ رفع الصورة · ${((progress ?? 0) * 100).round()}٪ من ${sizeLabel(context, v.photoBytes)}'),
          null,
        ),
      (UploadState.failed, _) => (
          BadgeKind.failed,
          context.tr('Upload failed — photo is safe on this phone', 'فشل الرفع — الصورة محفوظة على هذا الهاتف'),
          c.danger,
        ),
      (UploadState.waiting, _) => (
          BadgeKind.waiting,
          context.tr('Saved ${shortDateTime(context, v.capturedAt)} · ${sizeLabel(context, v.photoBytes)}',
              'حُفظت ${shortDateTime(context, v.capturedAt)} · ${sizeLabel(context, v.photoBytes)}'),
          null,
        ),
      (_, VerificationState.official) => (
          BadgeKind.official,
          context.tr('Official stamp · ${shortDateTime(context, v.verifiedAt ?? v.capturedAt)}',
              'ختم رسمي · ${shortDateTime(context, v.verifiedAt ?? v.capturedAt)}'),
          null,
        ),
      (_, VerificationState.rejected) => (BadgeKind.rejected, reasonText(context, v.reason), c.danger),
      (_, VerificationState.review) => (
          BadgeKind.review,
          context.tr('Photo received · a person will review it', 'استُلمت الصورة · ستُراجع يدوياً'),
          null,
        ),
      _ => (BadgeKind.pending, context.tr('Photo received · checking your visit', 'استُلمت الصورة · جارٍ التحقق من زيارتك'), null),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(JsRadius.xl),
        onTap: () => pushMission(context, MissionVisitScreen(visitId: v.visitId)),
        child: MissionCard(
          padding: const EdgeInsets.all(10),
          child: Column(children: [
            Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(width: 48, height: 48, child: MissionPhoto(visit: v)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(point?.name(context) ?? v.pointId, role: JsText.labelL, maxLines: 1),
                  const SizedBox(height: 2),
                  JsLabel(meta, role: JsText.bodyS, color: metaColor ?? c.textSecondary, maxLines: 2),
                ]),
              ),
              const SizedBox(width: 8),
              if (v.upload == UploadState.failed)
                OutlinedButton(
                  onPressed: () => MissionSyncService.instance.syncNow(force: true),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
                  child: Text(context.tr('Retry', 'إعادة')),
                )
              else
                MissionBadge(badge),
            ]),
            if (v.upload == UploadState.uploading) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(value: progress, minHeight: 4, color: JsColors.brass, backgroundColor: c.surfaceAlt),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
