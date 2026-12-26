import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../data/mission_catalog.dart';
import '../services/mission_visit_store.dart';
import '../services/offline_map_store.dart';
import '../widgets/mission_widgets.dart';
import 'discovery_map_screen.dart';
import 'sync_status_screen.dart';

/// Figma A1 "Offline maps" (with A2 as a sheet and A3 one tap away).
class OfflineMapsScreen extends StatefulWidget {
  const OfflineMapsScreen({super.key});

  @override
  State<OfflineMapsScreen> createState() => _OfflineMapsScreenState();
}

class _OfflineMapsScreenState extends State<OfflineMapsScreen> {
  final maps = OfflineMapStore.instance;
  int _photoBytes = 0;

  @override
  void initState() {
    super.initState();
    // A browser has no device storage for maps, and asking for it throws.
    if (!kIsWeb) unawaited(_load());
  }

  Future<void> _load() async {
    await maps.ensureLoaded();
    unawaited(maps.refreshManifest());
    final bytes = await MissionVisitStore.instance.photoBytesOnDevice();
    if (mounted) setState(() => _photoBytes = bytes);
  }

  Future<void> _download(OfflineRegion r) async {
    if (maps.wifiOnly) {
      final types = await Connectivity().checkConnectivity();
      final onWifi = types.contains(ConnectivityResult.wifi) || types.contains(ConnectivityResult.ethernet);
      if (!onWifi && mounted) {
        final go = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(ctx.tr('Use mobile data?', 'استخدام بيانات الجوال؟')),
            content: Text(ctx.tr(
              'You chose to download maps on Wi-Fi only. ${r.nameEn} is about ${sizeLabel(ctx, maps.stateOf(r.id).manifest?.bytes ?? r.estimatedBytes)}.',
              'اخترت تنزيل الخرائط عبر Wi-Fi فقط. حجم خريطة ${r.nameAr} نحو ${sizeLabel(ctx, maps.stateOf(r.id).manifest?.bytes ?? r.estimatedBytes)}.',
            )),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Wait for Wi-Fi', 'انتظر Wi-Fi'))),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Download anyway', 'نزّل الآن'))),
            ],
          ),
        );
        if (go != true) return;
      }
    }
    await maps.download(r.id);
    if (!mounted) return;
    final s = maps.stateOf(r.id);
    if (s.phase == MapPhase.failed && s.failure == MapFailure.storage) {
      await showStorageFullSheet(context, r, s.manifest?.bytes ?? r.estimatedBytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(
        title: context.tr('Offline maps', 'الخرائط دون إنترنت'),
        trailing: IconButton(
          tooltip: context.tr('Manage downloads', 'إدارة التنزيلات'),
          icon: Icon(Icons.tune, color: c.textPrimary),
          onPressed: () => pushMission(context, const ManageDownloadsScreen()),
        ),
      ),
      body: ListenableBuilder(
        listenable: maps,
        builder: (context, _) {
          final onPhone = <OfflineRegion>[];
          final available = <OfflineRegion>[];
          for (final r in MissionCatalog.regions) {
            final p = maps.stateOf(r.id).phase;
            (p == MapPhase.available || p == MapPhase.notHosted ? available : onPhone).add(r);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              JsLabel(context.tr('Explore without a signal', 'استكشف بلا تغطية'),
                  role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
              const SizedBox(height: 16),
              _StorageCard(mapBytes: maps.mapBytes, photoBytes: _photoBytes),
              if (!maps.hosted) ...[
                const SizedBox(height: 12),
                MissionCard(
                  color: c.warningBg,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.info_outline, color: c.warning),
                    const SizedBox(width: 10),
                    Expanded(
                      child: JsLabel(
                        context.tr(
                          'Offline maps will be available in a future update. Discovery points, photo missions and your passport already work.',
                          'ستتوفر الخرائط دون إنترنت في تحديث قادم. نقاط الاستكشاف ومهام التصوير وجوازك تعمل من الآن.',
                        ),
                        role: JsText.bodyS,
                      ),
                    ),
                  ]),
                ),
              ],
              if (onPhone.isNotEmpty) ...[
                const SizedBox(height: 20),
                JsLabel(context.tr('On this phone', 'على هذا الهاتف'), role: JsText.h3),
                const SizedBox(height: 10),
                for (final r in onPhone) _RegionRow(region: r, onDownload: () => _download(r)),
              ],
              const SizedBox(height: 20),
              JsLabel(context.tr('Available to download', 'متاحة للتنزيل'), role: JsText.h3),
              const SizedBox(height: 10),
              for (final r in available) _RegionRow(region: r, onDownload: () => _download(r)),
              const SizedBox(height: 12),
              MissionCard(
                color: c.oliveTint,
                padding: const EdgeInsets.all(12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.wifi, size: 18, color: c.textBrand),
                  const SizedBox(width: 10),
                  Expanded(
                    child: JsLabel(
                      context.tr(
                        'Download on Wi-Fi before you go. Downloaded maps, discovery points and stamps all work without internet.',
                        'نزّل الخرائط عبر Wi-Fi قبل أن تنطلق. الخرائط ونقاط الاستكشاف والأختام تعمل كلها دون إنترنت.',
                      ),
                      role: JsText.bodyS,
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => pushMission(context, const SyncStatusScreen()),
                icon: const Icon(Icons.sync),
                label: Text(context.tr('Sync status', 'حالة المزامنة')),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StorageCard extends StatelessWidget {
  const _StorageCard({required this.mapBytes, required this.photoBytes});
  final int mapBytes, photoBytes;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final total = mapBytes + photoBytes;
    final mapShare = total == 0 ? 0.0 : mapBytes / total;
    return MissionCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JsLabel(context.tr('Storage on this phone', 'التخزين على هذا الهاتف'), role: JsText.title),
        const SizedBox(height: 4),
        // Free space isn't shown: Flutter has no reliable cross-platform API
        // for it without another plugin. "Insufficient storage" is detected
        // while writing (Figma A2).
        JsLabel(context.tr('${sizeLabel(context, total)} used by JordanSide', '${sizeLabel(context, total)} مستخدمة من JordanSide'),
            role: JsText.bodyS, color: c.textSecondary),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 8,
            child: Row(children: [
              Expanded(flex: (mapShare * 1000).round().clamp(1, 1000), child: ColoredBox(color: c.primary)),
              Expanded(flex: ((1 - mapShare) * 1000).round().clamp(1, 1000), child: const ColoredBox(color: JsColors.brass)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 16, children: [
          _legend(context, c.primary, context.tr('Maps ${sizeLabel(context, mapBytes)}', 'الخرائط ${sizeLabel(context, mapBytes)}')),
          _legend(context, JsColors.brass,
              context.tr('Mission photos ${sizeLabel(context, photoBytes)}', 'صور المهام ${sizeLabel(context, photoBytes)}')),
        ]),
      ]),
    );
  }

  Widget _legend(BuildContext context, Color color, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        JsLabel(text, role: JsText.bodyS, color: context.js.textSecondary),
      ]);
}

/// Figma "Offline/Region Row".
class _RegionRow extends StatelessWidget {
  const _RegionRow({required this.region, required this.onDownload});
  final OfflineRegion region;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final maps = OfflineMapStore.instance;
    final s = maps.stateOf(region.id);
    final points = MissionCatalog.pointsIn(region.id).length;
    final size = sizeLabel(context, s.manifest?.bytes ?? s.installed?.bytes ?? region.estimatedBytes);
    final pointsText = points == 0
        ? context.tr('map only', 'خريطة فقط')
        : context.tr('$points discovery points', '$points نقاط استكشاف');

    final (String meta, Widget action, bool danger) = switch (s.phase) {
      MapPhase.downloaded => (
          context.tr('$size · $pointsText', '$size · $pointsText'),
          _btn(context, context.tr('Open', 'فتح'), () => pushMission(context, DiscoveryMapScreen(regionId: region.id)), filled: true),
          false,
        ),
      MapPhase.updateAvailable => (
          context.tr('New trails & points · update available', 'مسارات ونقاط جديدة · يتوفر تحديث'),
          _btn(context, context.tr('Update', 'تحديث'), onDownload),
          false,
        ),
      MapPhase.downloading => (
          context.tr('Downloading · ${(s.progress * 100).round()}% of $size', 'جارٍ التنزيل · ${(s.progress * 100).round()}٪ من $size'),
          _btn(context, context.tr('Pause', 'إيقاف مؤقت'), () => maps.pause(region.id)),
          false,
        ),
      MapPhase.paused => (
          context.tr('Paused · ${sizeLabel(context, s.received)} of $size', 'متوقف · ${sizeLabel(context, s.received)} من $size'),
          _btn(context, context.tr('Resume', 'استئناف'), onDownload),
          false,
        ),
      MapPhase.failed => (
          switch (s.failure) {
            MapFailure.storage => context.tr('Not enough space on this phone', 'لا توجد مساحة كافية على الهاتف'),
            MapFailure.corrupt => context.tr('Download damaged — try again', 'التنزيل تالف — حاول مجدداً'),
            MapFailure.server => context.tr('Map unavailable right now', 'الخريطة غير متاحة الآن'),
            _ => context.tr('Download interrupted · ${sizeLabel(context, s.received)} of $size kept',
                'انقطع التنزيل · حُفظ ${sizeLabel(context, s.received)} من $size'),
          },
          _btn(context, context.tr('Retry', 'إعادة'), onDownload),
          true,
        ),
      MapPhase.available => (
          context.tr('$size · $pointsText', '$size · $pointsText'),
          _btn(context, context.tr('Download', 'تنزيل'), onDownload, filled: true),
          false,
        ),
      MapPhase.notHosted => (
          context.tr('About $size · $pointsText', 'نحو $size · $pointsText'),
          _btn(context, context.tr('Points', 'النقاط'), semantics: context.tr('Points in ${region.nameEn}', 'نقاط ${region.nameAr}'), () => pushMission(context, DiscoveryMapScreen(regionId: region.id))),
          false,
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MissionCard(
        padding: const EdgeInsets.all(12),
        borderColor: danger ? c.danger.withValues(alpha: 0.6) : null,
        child: Column(children: [
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 52,
                height: 52,
                child: region.image == null
                    ? ColoredBox(color: c.oliveTint, child: Icon(Icons.map_outlined, color: c.textBrand))
                    : Image.asset(region.image!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: JsLabel(region.name(context), role: JsText.title, maxLines: 1)),
                  if (s.phase == MapPhase.downloaded) ...[const SizedBox(width: 6), const MissionBadge(BadgeKind.downloaded)],
                  if (s.phase == MapPhase.updateAvailable) ...[const SizedBox(width: 6), const MissionBadge(BadgeKind.update)],
                ]),
                const SizedBox(height: 2),
                JsLabel(meta, role: JsText.bodyS, color: danger ? c.danger : c.textSecondary, maxLines: 2),
              ]),
            ),
            const SizedBox(width: 8),
            action,
          ]),
          if (s.phase == MapPhase.downloading || s.phase == MapPhase.paused || (s.phase == MapPhase.failed && s.received > 0)) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: s.progress,
                minHeight: 5,
                backgroundColor: c.surfaceAlt,
                color: danger ? c.danger : JsColors.brass,
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _btn(BuildContext context, String label, VoidCallback? onTap, {bool filled = false, String? semantics}) {
    const size = Size(0, 38);
    const pad = EdgeInsets.symmetric(horizontal: 14);
    return filled
        ? ElevatedButton(onPressed: onTap, style: ElevatedButton.styleFrom(minimumSize: size, padding: pad), child: Text(label, semanticsLabel: semantics))
        : OutlinedButton(onPressed: onTap, style: OutlinedButton.styleFrom(minimumSize: size, padding: pad), child: Text(label, semanticsLabel: semantics));
  }
}

/// Figma A2 "Not enough space". Offers the least-recently-opened maps.
Future<void> showStorageFullSheet(BuildContext context, OfflineRegion region, int needed) {
  final maps = OfflineMapStore.instance;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.js.surface,
    builder: (ctx) {
      final c = ctx.js;
      final candidates = maps.leastRecentlyUsed().where((e) => e.key != region.id).take(2).toList();
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Icon(Icons.sd_storage_outlined, size: 36, color: c.danger),
            const SizedBox(height: 10),
            JsLabel(ctx.tr('Not enough space for ${region.nameEn}', 'لا توجد مساحة كافية لـ${region.nameAr}'),
                role: JsText.h3, align: TextAlign.center),
            const SizedBox(height: 8),
            JsLabel(
              ctx.tr(
                'This map needs ${sizeLabel(ctx, needed)} and your phone ran out of space while downloading. Free up space, or remove a map you no longer need.',
                'تحتاج هذه الخريطة إلى ${sizeLabel(ctx, needed)} ونفدت مساحة هاتفك أثناء التنزيل. وفّر مساحة، أو احذف خريطة لم تعد تحتاجها.',
              ),
              role: JsText.bodyM,
              color: c.textSecondary,
              align: TextAlign.center,
            ),
            const SizedBox(height: 14),
            for (final e in candidates)
              MissionCard(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      JsLabel('${MissionCatalog.region(e.key)?.name(ctx) ?? e.key} · ${sizeLabel(ctx, e.value.bytes)}', role: JsText.labelL),
                      JsLabel(
                        e.value.lastOpenedAt == null
                            ? ctx.tr('Not opened yet', 'لم تُفتح بعد')
                            : ctx.tr('Last opened ${shortDateTime(ctx, e.value.lastOpenedAt!.toUtc())}',
                                'آخر فتح ${shortDateTime(ctx, e.value.lastOpenedAt!.toUtc())}'),
                        role: JsText.bodyS,
                        color: c.textSecondary,
                      ),
                    ]),
                  ),
                  TextButton(
                    onPressed: () async {
                      await maps.remove(e.key);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(ctx.tr('Remove', 'حذف'), style: TextStyle(color: c.danger)),
                  ),
                ]),
              ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(ctx);
                pushMission(context, const ManageDownloadsScreen());
              },
              child: Text(ctx.tr('Manage downloads', 'إدارة التنزيلات')),
            ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('Not now', 'ليس الآن'))),
          ]),
        ),
      );
    },
  );
}

/// Figma A3 "Downloaded maps".
class ManageDownloadsScreen extends StatelessWidget {
  const ManageDownloadsScreen({super.key});

  Future<void> _confirmRemove(BuildContext context, OfflineRegion r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Remove the ${r.nameEn} map?', 'حذف خريطة ${r.nameAr}؟')),
        content: Text(ctx.tr(
          'Removing a map keeps your stamps, mission photos and visits that are waiting to sync.',
          'حذف الخريطة يُبقي أختامك وصور مهامك والزيارات التي تنتظر المزامنة.',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Cancel', 'إلغاء'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Remove', 'حذف'))),
        ],
      ),
    );
    if (ok == true) await OfflineMapStore.instance.remove(r.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final maps = OfflineMapStore.instance;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Downloaded maps', 'الخرائط المنزّلة')),
      body: ListenableBuilder(
        listenable: maps,
        builder: (context, _) {
          final installed = MissionCatalog.regions.where((r) => maps.stateOf(r.id).isOnPhone).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              JsLabel(context.tr('${sizeLabel(context, maps.mapBytes)} on this phone', '${sizeLabel(context, maps.mapBytes)} على هذا الهاتف'),
                  role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
              const SizedBox(height: 16),
              if (installed.isEmpty)
                MissionCard(child: JsLabel(context.tr('No maps on this phone yet.', 'لا توجد خرائط على هذا الهاتف بعد.'))),
              for (final r in installed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: MissionCard(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          JsLabel(r.name(context), role: JsText.title),
                          const SizedBox(height: 2),
                          JsLabel(
                            maps.stateOf(r.id).phase == MapPhase.updateAvailable
                                ? context.tr('${sizeLabel(context, maps.stateOf(r.id).installed!.bytes)} · update available',
                                    '${sizeLabel(context, maps.stateOf(r.id).installed!.bytes)} · يتوفر تحديث')
                                : context.tr(
                                    '${sizeLabel(context, maps.stateOf(r.id).installed!.bytes)} · ${MissionCatalog.pointsIn(r.id).length} points · up to date',
                                    '${sizeLabel(context, maps.stateOf(r.id).installed!.bytes)} · ${MissionCatalog.pointsIn(r.id).length} نقاط · محدّثة'),
                            role: JsText.bodyS,
                            color: c.textSecondary,
                          ),
                        ]),
                      ),
                      if (maps.stateOf(r.id).phase == MapPhase.updateAvailable)
                        TextButton(onPressed: () => maps.download(r.id), child: Text(context.tr('Update', 'تحديث'))),
                      IconButton(
                        tooltip: context.tr('Remove', 'حذف'),
                        icon: Icon(Icons.delete_outline, color: c.danger),
                        onPressed: () => _confirmRemove(context, r),
                      ),
                    ]),
                  ),
                ),
              const SizedBox(height: 8),
              MissionCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  SwitchListTile(
                    value: maps.wifiOnly,
                    onChanged: maps.setWifiOnly,
                    title: Text(context.tr('Download on Wi-Fi only', 'التنزيل عبر Wi-Fi فقط'), style: JsType.of(context, JsText.labelL)),
                    subtitle: Text(context.tr('Saves mobile data', 'يوفّر بيانات الجوال'), style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
                  ),
                  Divider(height: 1, color: c.border),
                  SwitchListTile(
                    value: maps.autoUpdate,
                    onChanged: maps.setAutoUpdate,
                    title: Text(context.tr('Update maps automatically', 'تحديث الخرائط تلقائياً'), style: JsType.of(context, JsText.labelL)),
                    subtitle: Text(context.tr('When on Wi-Fi', 'عند الاتصال بشبكة Wi-Fi'), style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              JsLabel(
                context.tr(
                  'Removing a map keeps your stamps, mission photos and visits that are waiting to sync.',
                  'حذف الخريطة يُبقي أختامك وصور مهامك والزيارات التي تنتظر المزامنة.',
                ),
                role: JsText.bodyS,
                color: c.textSecondary,
              ),
              const SizedBox(height: 8),
              JsLabel(
                context.tr('Map data © OpenStreetMap contributors (ODbL).', 'بيانات الخرائط © المساهمون في OpenStreetMap (ODbL).'),
                role: JsText.bodyS,
                color: c.textTertiary,
              ),
            ],
          );
        },
      ),
    );
  }
}
