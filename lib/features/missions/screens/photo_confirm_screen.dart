import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../mission_config.dart';
import '../models/discovery_point.dart';
import '../services/geo.dart';
import '../services/mission_sync_service.dart';
import '../services/mission_visit_store.dart';
import '../widgets/mission_widgets.dart';
import 'mission_visit_screen.dart';
import 'provisional_stamp_screen.dart';

/// Figma E1 "Your moment": review, then Retake or Confirm & save.
///
/// Pops `false` on Retake (the camera deletes the photo) and replaces itself
/// with F1 after a successful save.
class PhotoConfirmScreen extends StatefulWidget {
  const PhotoConfirmScreen({
    super.key,
    required this.point,
    required this.photoPath,
    required this.fix,
    required this.captureSessionId,
    this.config = MissionConfig.standard,
    this.capturedAt,
  });

  final DiscoveryPoint point;
  final String photoPath;
  final LocationFix fix;
  final String captureSessionId;
  final MissionConfig config;
  final DateTime? capturedAt;

  @override
  State<PhotoConfirmScreen> createState() => _PhotoConfirmScreenState();
}

class _PhotoConfirmScreenState extends State<PhotoConfirmScreen> {
  bool _saving = false;
  late final DateTime _shownAt = (widget.capturedAt ?? DateTime.now()).toUtc();

  Future<void> _confirm() async {
    setState(() => _saving = true);
    try {
      final visit = await MissionVisitStore.instance.recordCapture(
        point: widget.point,
        capturedPhotoPath: widget.photoPath,
        fix: widget.fix,
        captureSessionId: widget.captureSessionId,
      );
      // Upload starts by itself if there is a connection; otherwise later.
      unawaited(MissionSyncService.instance.syncNow());
      if (!mounted) return;
      final nav = Navigator.of(context);
      // Camera → confirm → F1: the camera is closed once the visit is saved.
      nav.pop(true);
      nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => ProvisionalStampScreen(visitId: visit.visitId)));
    } on DuplicateVisitException catch (e) {
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.pop(false);
      nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => MissionVisitScreen(visitId: e.existing.visitId)));
    } on FileSystemException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.tr('Couldn’t save the photo on this phone (${e.message}). Free some space and try again.',
            'تعذّر حفظ الصورة على هذا الهاتف (${e.message}). وفّر بعض المساحة وحاول مجدداً.')),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final d = distanceMeters(widget.fix.latitude, widget.fix.longitude, widget.point.latitude, widget.point.longitude);
    final radius = widget.config.visitRadiusMeters.round();
    final acc = widget.fix.accuracyMeters.round();
    final quality = acc <= 15
        ? context.tr('good', 'جيدة')
        : acc <= widget.config.maxAccuracyMeters
            ? context.tr('fair', 'مقبولة')
            : context.tr('weak', 'ضعيفة');
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: c.canvas,
        appBar: JsTopBar(title: context.tr('Your moment', 'لحظتك'), onBack: _saving ? () {} : () => Navigator.pop(context, false)),
        bottomNavigationBar: JsCtaBar(children: [
          PrivacyNote(context.tr(
            'The photo will remain private in your Trip History. Your stamp will appear immediately as provisional and become official after verification.',
            'ستبقى الصورة خاصة في سجل رحلاتك. سيظهر ختمك فوراً كختم مؤقت ويصبح رسمياً بعد التحقق.',
          )),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _saving ? null : () => Navigator.pop(context, false),
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(context.tr('Retake', 'إعادة الالتقاط')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _confirm,
                icon: _saving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check),
                label: Text(context.tr('Confirm & save', 'تأكيد وحفظ')),
              ),
            ),
          ]),
        ]),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            JsLabel(widget.point.name(context), role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(JsRadius.xl),
              child: SizedBox(
                height: (MediaQuery.sizeOf(context).height * 0.42).clamp(220.0, 420.0),
                child: Stack(fit: StackFit.expand, children: [
                  Image.file(
                    File(widget.photoPath),
                    fit: BoxFit.cover,
                    cacheWidth: 1000,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: c.surfaceAlt,
                      child: Icon(Icons.photo_outlined, color: c.textTertiary),
                    ),
                  ),
                  const PositionedDirectional(top: 10, start: 10, child: MissionBadge(BadgeKind.private)),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            MissionCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(children: [
                InfoRow(icon: Icons.event_outlined, label: context.tr('Captured', 'وقت الالتقاط'), value: captureDateTime(context, _shownAt)),
                Divider(height: 1, color: c.border),
                InfoRow(
                  icon: Icons.place_outlined,
                  label: context.tr('Location', 'الموقع'),
                  value: context.tr('Inside the $radius m area · ${formatDistance(d)} from the point',
                      'داخل نطاق $radius م · على بُعد ${formatDistance(d, arabic: true)} من النقطة'),
                ),
                Divider(height: 1, color: c.border),
                InfoRow(
                  icon: Icons.gps_fixed,
                  label: context.tr('GPS accuracy', 'دقة الموقع'),
                  value: context.tr('±$acc m · $quality', '±$acc م · $quality'),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
