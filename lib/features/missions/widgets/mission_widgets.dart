import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../models/discovery_point.dart';
import '../models/mission_visit.dart';
import '../services/mission_sync_service.dart';
import '../services/mission_visit_store.dart';

void pushMission(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// "142 MB" / "1.2 GB" (Arabic: "142 م.ب").
String sizeLabel(BuildContext context, int bytes) {
  final mb = bytes / (1024 * 1024);
  if (mb >= 1024) {
    final gb = (mb / 1024).toStringAsFixed(1);
    return context.tr('$gb GB', '$gb ج.ب');
  }
  final v = mb < 10 ? mb.toStringAsFixed(1) : mb.round().toString();
  return context.tr('$v MB', '$v م.ب');
}

const _enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _arDays = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _enMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _arMonths = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];

String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// "Fri 20 Nov 2026 · 10:42" (local time).
String captureDateTime(BuildContext context, DateTime utc, {bool weekday = true}) {
  final d = utc.toLocal();
  if (context.isRtl) {
    final w = weekday ? '${_arDays[d.weekday - 1]} ' : '';
    return '$w${d.day} ${_arMonths[d.month - 1]} ${d.year} · ${_hm(d)}';
  }
  final w = weekday ? '${_enDays[d.weekday - 1]} ' : '';
  return '$w${d.day} ${_enMonths[d.month - 1]} ${d.year} · ${_hm(d)}';
}

/// "20 Nov · 10:42".
String shortDateTime(BuildContext context, DateTime utc) {
  final d = utc.toLocal();
  return context.isRtl
      ? '${d.day} ${_arMonths[d.month - 1]} · ${_hm(d)}'
      : '${d.day} ${_enMonths[d.month - 1]} · ${_hm(d)}';
}

String clockTime(DateTime utc) => _hm(utc.toLocal());

/// Rounded card used across mission screens.
class MissionCard extends StatelessWidget {
  const MissionCard({super.key, required this.child, this.color, this.padding = const EdgeInsets.all(16), this.borderColor});
  final Widget child;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? context.js.surface,
          borderRadius: BorderRadius.circular(JsRadius.xl),
          border: Border.all(color: borderColor ?? (color == null ? context.js.border : Colors.transparent)),
        ),
        // Touch feedback of rows inside the card is drawn on this Material.
        child: Material(type: MaterialType.transparency, child: child),
      );
}

/// Figma "Mission/Status Badge".
enum BadgeKind { pending, review, official, rejected, offline, private, downloaded, uploading, waiting, failed, notVisited, update }

class MissionBadge extends StatelessWidget {
  const MissionBadge(this.kind, {super.key, this.label});
  final BadgeKind kind;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final (Color bg, Color fg, IconData icon, String text) = switch (kind) {
      BadgeKind.pending => (JsColors.brass.withValues(alpha: 0.22), c.textPrimary, Icons.schedule, context.tr('Pending', 'بانتظار التحقق')),
      BadgeKind.review => (JsColors.brass.withValues(alpha: 0.22), c.textPrimary, Icons.manage_search, context.tr('Under review', 'قيد المراجعة')),
      BadgeKind.official => (c.successBg, c.success, Icons.verified_outlined, context.tr('Official', 'رسمي')),
      BadgeKind.rejected => (c.dangerBg, c.danger, Icons.error_outline, context.tr('Not verified', 'لم يُتحقَّق')),
      BadgeKind.offline => (c.surfaceAlt, c.textSecondary, Icons.cloud_off_outlined, context.tr('Offline', 'دون اتصال')),
      BadgeKind.private => (c.surface.withValues(alpha: 0.92), c.textPrimary, Icons.lock_outline, context.tr('Private', 'خاص')),
      BadgeKind.downloaded => (c.successBg, c.success, Icons.check_circle_outline, context.tr('Downloaded', 'تم التنزيل')),
      BadgeKind.uploading => (JsColors.brass.withValues(alpha: 0.22), c.textPrimary, Icons.cloud_upload_outlined, context.tr('Uploading', 'جارٍ الرفع')),
      BadgeKind.waiting => (c.surfaceAlt, c.textSecondary, Icons.hourglass_empty, context.tr('Waiting', 'بالانتظار')),
      BadgeKind.failed => (c.dangerBg, c.danger, Icons.sync_problem, context.tr('Upload failed', 'فشل الرفع')),
      BadgeKind.notVisited => (c.surfaceAlt, c.textSecondary, Icons.place_outlined, context.tr('Not visited', 'لم تُزر')),
      BadgeKind.update => (JsColors.brass.withValues(alpha: 0.22), c.textPrimary, Icons.update, context.tr('Update', 'تحديث')),
    };
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 10, 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(JsRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: fg),
        const SizedBox(width: 4),
        Flexible(child: Text(label ?? text, style: JsType.of(context, JsText.labelM, color: fg).copyWith(fontSize: 11))),
      ]),
    );
  }
}

BadgeKind badgeForVisit(MissionVisit v) => switch (v.verification) {
      VerificationState.official => BadgeKind.official,
      VerificationState.rejected => BadgeKind.rejected,
      VerificationState.review => BadgeKind.review,
      _ => BadgeKind.pending,
    };

/// Figma "Mission/Type Chip".
class MissionTypeChip extends StatelessWidget {
  const MissionTypeChip(this.type, {super.key});
  final MissionType type;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 10, 4),
      decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(type.icon, size: 13, color: c.textBrand),
        const SizedBox(width: 4),
        Flexible(child: Text(type.label(context), style: JsType.of(context, JsText.labelM, color: c.textBrand).copyWith(fontSize: 11))),
      ]),
    );
  }
}

/// Label + value row with a leading icon (E1, F1, G1, H1, I2).
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.icon, required this.label, required this.value, this.trailing, this.valueColor});
  final IconData icon;
  final String label, value;
  final Widget? trailing;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: c.textSecondary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(label, role: JsText.bodyS, color: c.textSecondary),
            const SizedBox(height: 2),
            JsLabel(value, role: JsText.labelL, color: valueColor),
          ]),
        ),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

/// Lock icon + text on the olive tint (privacy notes).
class PrivacyNote extends StatelessWidget {
  const PrivacyNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return MissionCard(
      color: c.oliveTint,
      padding: const EdgeInsets.all(12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.lock_outline, size: 18, color: c.textBrand),
        const SizedBox(width: 10),
        Expanded(child: JsLabel(text, role: JsText.bodyS, color: c.textPrimary)),
      ]),
    );
  }
}

/// A full-screen explanation with an icon and up to two actions
/// (camera / location permission and error states D2–D4, D6).
class MissionStatePanel extends StatelessWidget {
  const MissionStatePanel({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.danger = false,
  });

  final IconData icon;
  final String title, body, primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    // Scrolls on a short screen or with large text; otherwise fills it.
    return CustomScrollView(slivers: [SliverFillRemaining(hasScrollBody: false, child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(children: [
        const Spacer(),
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(color: danger ? c.dangerBg : c.oliveTint, shape: BoxShape.circle),
          child: Icon(icon, size: 40, color: danger ? c.danger : c.textBrand),
        ),
        const SizedBox(height: 24),
        JsLabel(title, role: JsText.h2, align: TextAlign.center),
        const SizedBox(height: 12),
        JsLabel(body, role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
        const Spacer(flex: 2),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(onPressed: onPrimary, child: Text(primaryLabel)),
        ),
        if (secondaryLabel != null) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
          ),
        ],
      ]),
    ))]);
  }
}

/// Shows a mission photo: the private copy on this phone, or — after safe
/// local cleanup — a short-lived signed URL for the owner's private object.
/// Never a public URL.
class MissionPhoto extends StatelessWidget {
  const MissionPhoto({super.key, required this.visit, this.fit = BoxFit.cover});
  final MissionVisit visit;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final store = MissionVisitStore.instance;
    final File? local = visit.localPhotoRemoved ? null : _safeFile(store);
    if (local != null) {
      return Image.file(local, fit: fit, cacheWidth: 900, errorBuilder: (_, _, _) => _placeholder(context));
    }
    final path = visit.remotePath;
    if (path == null) return _placeholder(context);
    return FutureBuilder<String>(
      future: MissionSyncService.instance.backend.signedPhotoUrl(path),
      builder: (context, snap) {
        if (!snap.hasData) return _placeholder(context, loading: snap.connectionState == ConnectionState.waiting);
        return Image.network(snap.data!, fit: fit, errorBuilder: (_, _, _) => _placeholder(context));
      },
    );
  }

  File? _safeFile(MissionVisitStore store) {
    try {
      return store.photoFile(visit);
    } catch (_) {
      return null;
    }
  }

  Widget _placeholder(BuildContext context, {bool loading = false}) => ColoredBox(
        color: context.js.surfaceAlt,
        child: Center(
          child: loading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(Icons.photo_outlined, color: context.js.textTertiary),
        ),
      );
}

/// Explains a server reason code in plain words.
String reasonText(BuildContext context, String? reason) => switch (reason) {
      'too_far' => context.tr('Location too far from the point', 'الموقع بعيد عن النقطة'),
      'location_too_inaccurate' => context.tr('GPS accuracy too low', 'دقة الموقع منخفضة'),
      'capture_in_future' || 'capture_too_old' => context.tr('Capture time could not be confirmed', 'تعذّر تأكيد وقت الالتقاط'),
      'unknown_point' => context.tr('This point is no longer active', 'هذه النقطة لم تعد فعّالة'),
      'already_submitted' => context.tr('Already submitted for this point', 'سبق إرسال زيارة لهذه النقطة'),
      'mock_location' => context.tr('Location source needs a review', 'مصدر الموقع يحتاج إلى مراجعة'),
      'impossible_travel' => context.tr('Travel time needs a review', 'وقت التنقّل يحتاج إلى مراجعة'),
      'clock_skew' => context.tr('Phone clock needs a review', 'ساعة الهاتف تحتاج إلى مراجعة'),
      null => '',
      _ => reason,
    };

/// Human description of why sync can't run.
String blockedText(BuildContext context, String reason) => switch (reason) {
      'demo' => context.tr(
          'Demo account: visits stay on this phone and are never uploaded or verified.',
          'حساب تجريبي: تبقى الزيارات على هذا الهاتف ولا تُرفع ولا يُتحقَّق منها.'),
      'signed_out' => context.tr('Sign in to upload and verify your visits.', 'سجّل الدخول لرفع زياراتك والتحقق منها.'),
      'not_deployed' => context.tr(
          'Verification isn’t live yet. Your visits are safe on this phone and will upload once it is.',
          'التحقق غير متاح بعد. زياراتك محفوظة على هذا الهاتف وستُرفع عند تفعيله.'),
      _ => reason,
    };
