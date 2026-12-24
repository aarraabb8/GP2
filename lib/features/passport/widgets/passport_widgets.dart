import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/brand/js_logo.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../missions/models/mission_visit.dart';
import '../../rewards/widgets/reward_widgets.dart';
import '../progress/passport_progress.dart';
import '../data/passport_catalog.dart';
import '../data/passport_repository.dart';
import '../models/passport_models.dart';
import 'stamp_art.dart';

/// Localised "18 OCT 2026" / "18 أكتوبر 2026".
String stampDate(BuildContext context, DateTime d) {
  const en = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
  const ar = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  final day = d.day.toString().padLeft(2, '0');
  return context.isRtl ? '$day ${ar[d.month - 1]} ${d.year}' : '$day ${en[d.month - 1]} ${d.year}';
}

String methodLabel(BuildContext context, CheckInMethod m) => switch (m) {
      CheckInMethod.venueQr => context.tr('Venue QR', 'رمز QR في المكان'),
      CheckInMethod.location => context.tr('Location check-in', 'تسجيل الوصول بالموقع'),
      CheckInMethod.staffCode => context.tr('Staff code', 'رمز الموظف'),
      CheckInMethod.demo => context.tr('Demo check-in (local only)', 'تسجيل تجريبي (على الجهاز فقط)'),
      CheckInMethod.photoMission => context.tr('Photo mission · verified by JordanSide', 'مهمة تصوير · تحقّق منها JordanSide'),
    };

/// Stable small tilt per stamp, so collected stamps look hand-pressed.
double stampTilt(String id) {
  const tilts = [-2.0, 1.5, -1.0, 2.5, -1.5, 1.0];
  return tilts[id.codeUnits.fold<int>(0, (a, b) => a + b) % tilts.length] * math.pi / 180;
}

/// Postage-stamp frame shared by every destination (Figma "Passport/Stamp").
///
/// Collected: perforated edge, ink frame, art and name in the region ink,
/// collection date. Locked: dashed edge, faint art, "Locked".
/// Photo missions add two states: Pending (brass dashed edge, "PENDING" tag,
/// "PROVISIONAL") and Rejected (danger edge, faint art, "NOT VERIFIED").
/// An official mission stamp looks exactly like any collected stamp.
class PassportStampView extends StatelessWidget {
  const PassportStampView({
    super.key,
    required this.stamp,
    this.collected,
    this.mission,
    this.small = false,
    this.tilt = true,
    this.onTap,
  });

  final PassportStamp stamp;
  final CollectedStamp? collected;

  /// Status of a photo-mission visit for this stamp, when there is one and
  /// the stamp is not otherwise collected.
  final MissionStampStatus? mission;
  final bool small;
  final bool tilt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final region = PassportCatalog.region(stamp.regionId);
    final ink = region.ink(context);
    final pending = collected == null && mission == MissionStampStatus.pending;
    final rejected = collected == null && mission == MissionStampStatus.rejected;
    final got = collected != null || mission == MissionStampStatus.official;
    final w = small ? 80.0 : 136.0;
    final h = small ? 100.0 : 172.0;
    final art = small ? 48.0 : 84.0;
    final label = pending
        ? '${stamp.name(context)}, ${context.tr('pending verification', 'بانتظار التحقق')}'
        : rejected
            ? '${stamp.name(context)}, ${context.tr('not verified', 'لم يُتحقَّق')}'
            : got
                ? '${stamp.name(context)}, ${context.tr('collected', 'مجمَّع')}${collected == null ? '' : ' ${stampDate(context, collected!.collectedAt)}'}'
                : '${stamp.name(context)}, ${context.tr('locked', 'غير مجمَّع')}';
    final meta = pending
        ? context.tr('PROVISIONAL', 'مؤقت')
        : rejected
            ? context.tr('NOT VERIFIED', 'لم يُتحقَّق')
            : got
                ? (collected == null ? context.tr('OFFICIAL', 'رسمي') : stampDate(context, collected!.collectedAt))
                : context.tr('LOCKED', 'لم يُجمع بعد');
    final artOpacity = pending ? 0.75 : rejected ? 0.3 : got ? 1.0 : 0.22;

    Widget body = SizedBox(
      width: w,
      height: h,
      child: CustomPaint(
        painter: _StampFramePainter(
          paper: got || pending ? c.surface : c.canvas,
          edge: pending
              ? JsColors.brass
              : rejected
                  ? c.danger
                  : got
                      ? c.borderStrong
                      : c.border,
          ink: got ? ink.withValues(alpha: 0.5) : null,
          locked: !got,
          small: small,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(small ? 8 : 14, small ? 9 : 16, small ? 8 : 14, small ? 6 : 12),
          child: Column(
            children: [
              Opacity(
                opacity: artOpacity,
                child: CustomPaint(size: Size.square(art), painter: StampArtPainter(stamp.id, ink)),
              ),
              SizedBox(height: small ? 2 : 6),
              Expanded(
                child: Text(
                  stamp.name(context),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: JsType.of(context, JsText.labelM, color: got || pending ? ink : c.textTertiary)
                      .copyWith(fontSize: small ? 10 : null, height: 1.15),
                ),
              ),
              if (!small)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!got && !pending && !rejected) ...[Icon(Icons.lock_outline, size: 11, color: c.textTertiary), const SizedBox(width: 3)],
                    Flexible(
                      child: Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: JsType.of(context, JsText.caps,
                                color: rejected ? c.danger : (got || pending ? c.textSecondary : c.textTertiary))
                            .copyWith(fontSize: 9),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
    if (pending) {
      body = Stack(clipBehavior: Clip.none, children: [
        body,
        PositionedDirectional(
          top: small ? -6 : -8,
          end: small ? -4 : -6,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: small ? 4 : 6, vertical: 2),
            decoration: BoxDecoration(color: JsColors.brass, borderRadius: BorderRadius.circular(4)),
            child: Text(
              context.tr('PENDING', 'مؤقت'),
              style: JsType.of(context, JsText.caps, color: JsColors.basalt).copyWith(fontSize: small ? 7 : 9),
            ),
          ),
        ),
      ]);
    }
    if (got && tilt) body = Transform.rotate(angle: stampTilt(stamp.id), child: body);
    return Semantics(
      button: onTap != null,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: body),
      ),
    );
  }
}

class _StampFramePainter extends CustomPainter {
  const _StampFramePainter({required this.paper, required this.edge, required this.ink, required this.locked, required this.small});
  final Color paper, edge;
  final Color? ink;
  final bool locked, small;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    canvas.drawRRect(r, Paint()..color = paper);
    final edgePaint = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = small ? 1.5 : 2;
    final dash = locked ? (6.0, 4.0) : (1.5, 3.5);
    for (final metric in (Path()..addRRect(r.deflate(1))).computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, math.min(d + dash.$1, metric.length)), edgePaint);
        d += dash.$1 + dash.$2;
      }
    }
    if (ink != null) {
      final inset = small ? 6.0 : 10.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(inset, inset, size.width - inset, size.height - inset), const Radius.circular(3)),
        Paint()
          ..color = ink!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(_StampFramePainter o) =>
      o.paper != paper || o.edge != edge || o.ink != ink || o.locked != locked || o.small != small;
}

/// The circular Digital Passport seal (Figma "Logo/Passport Seal").
class PassportSeal extends StatelessWidget {
  const PassportSeal({super.key, this.size = 96, this.onDark = true});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final ink = onDark ? JsColors.brass : JsColors.olive;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(size: Size.square(size), painter: _SealPainter(ink, size >= 72)),
            JsLogoMark(
              size: size * 0.48,
              colorway: onDark ? JsLogoColorway.brass : JsLogoColorway.light,
              semanticLabel: null,
            ),
          ],
        ),
      ),
    );
  }
}

class _SealPainter extends CustomPainter {
  const _SealPainter(this.ink, this.legend);
  final Color ink;
  final bool legend;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final p = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(c, r - 2, p..strokeWidth = r * 0.03);
    canvas.drawCircle(c, r * 0.88, p..strokeWidth = r * 0.012);
    canvas.drawCircle(c, r * 0.56, p..strokeWidth = r * 0.012);
    if (!legend) return;
    const text = 'JORDANSIDE · DIGITAL PASSPORT · EXPLORE JORDAN · ';
    final step = 2 * math.pi / text.length;
    for (var i = 0; i < text.length; i++) {
      final tp = TextPainter(
        text: TextSpan(text: text[i], style: TextStyle(fontFamily: JsFonts.ui, fontSize: r * 0.11, color: ink, fontWeight: FontWeight.w500)),
        textDirection: TextDirection.ltr,
      )..layout();
      final a = -math.pi / 2 + i * step;
      canvas.save();
      canvas.translate(c.dx + r * 0.75 * math.cos(a), c.dy + r * 0.75 * math.sin(a));
      canvas.rotate(a + math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SealPainter o) => o.ink != ink || o.legend != legend;
}

/// Thin progress bar in a region ink. Fills from the reading start.
class InkProgress extends StatelessWidget {
  const InkProgress({super.key, required this.value, required this.color, this.height = 4, this.track});
  final double value;
  final Color color;
  final Color? track;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: value,
          minHeight: height,
          color: color,
          backgroundColor: track ?? context.js.surfaceAlt,
        ),
      );
}

/// Passport cover card (Figma "Passport cover").
class PassportCover extends StatelessWidget {
  const PassportCover({super.key, required this.holder, required this.store, this.level, this.petraCover = false});
  final String holder;
  final PassportStore store;

  /// Silver adds a badge, Gold a gold frame as well. Null shows neither.
  final ExplorerLevel? level;

  /// The "Petra passport cover" reward.
  final bool petraCover;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final gold = level?.number == 3;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.ablaqDark,
        image: petraCover
            ? DecorationImage(
                image: const AssetImage(JsImages.petra),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(JsColors.basalt.withValues(alpha: 0.72), BlendMode.srcOver),
              )
            : null,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.accent, width: gold ? 3 : 1),
        boxShadow: [BoxShadow(color: JsColors.basalt.withValues(alpha: 0.18), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Row(
        children: [
          const PassportSeal(size: 88),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                JsLabel(context.tr('JORDANSIDE · DIGITAL PASSPORT', 'جوردن سايد · الجواز الرقمي'),
                    role: JsText.caps, color: c.accent),
                const SizedBox(height: 4),
                JsLabel(holder, role: JsText.h2, color: JsColors.limestone, maxLines: 1),
                const SizedBox(height: 4),
                JsLabel(
                  context.tr(
                    '${store.count} of ${store.total} stamps · ${store.regionsStarted} of ${PassportCatalog.regions.length} regions',
                    '${store.count} من ${store.total} ختماً · ${store.regionsStarted} من ${PassportCatalog.regions.length} مناطق',
                  ),
                  role: JsText.bodyS,
                  color: const Color(0xFFC3CEC6),
                ),
                const SizedBox(height: 10),
                InkProgress(value: store.count / store.total, color: c.accent, track: Colors.white24),
                if (level != null && level!.number > 1) ...[
                  const SizedBox(height: 10),
                  LevelPill(level: level!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Region page card for the passport overview grid.
class RegionCard extends StatelessWidget {
  const RegionCard({super.key, required this.region, required this.store, required this.onTap});
  final PassportRegion region;
  final PassportStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final p = store.progress(region.id);
    final ink = region.ink(context);
    final got = PassportCatalog.stampsIn(region.id).where((s) => store.isCollected(s.id)).take(3).toList();
    return Semantics(
      button: true,
      label: '${region.name(context)}, ${p.collected} ${context.tr('of', 'من')} ${p.total}',
      child: ExcludeSemantics(
        child: Material(
          color: c.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: c.border)),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 28, height: 4, decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 8),
                  JsLabel(region.name(context), role: JsText.title, maxLines: 1),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 30,
                    child: got.isEmpty
                        ? Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: JsLabel(context.tr('Not started', 'لم تبدأ بعد'), role: JsText.bodyS, color: c.textTertiary),
                          )
                        : Row(children: [
                            for (final s in got)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(end: 2),
                                child: CustomPaint(size: const Size.square(30), painter: StampArtPainter(s.id, ink)),
                              ),
                          ]),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    JsLabel('${p.collected} / ${p.total}', role: JsText.labelM, color: p.collected > 0 ? c.textPrimary : c.textTertiary),
                    const SizedBox(width: 8),
                    Expanded(child: InkProgress(value: p.fraction, color: ink)),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Optional achievement seal (Figma "Passport/Achievement").
class AchievementSeal extends StatelessWidget {
  const AchievementSeal({super.key, required this.progress, this.size = 72});
  final AchievementProgress progress;
  final double size;

  static IconData iconFor(AchievementRule r) => switch (r) {
        AchievementRule.anyStamp => Icons.workspace_premium_outlined,
        AchievementRule.regionComplete => Icons.verified_outlined,
        AchievementRule.heritage => Icons.account_balance_outlined,
        AchievementRule.nature => Icons.eco_outlined,
        AchievementRule.adventure => Icons.terrain_outlined,
        AchievementRule.hidden => Icons.auto_awesome_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final earned = progress.earned;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: earned ? c.oliveTint : c.canvas,
        border: Border.all(color: earned ? c.accent : c.borderStrong, width: earned ? 3 : 1.5),
      ),
      child: Icon(iconFor(progress.achievement.rule), size: size * 0.42, color: earned ? c.textBrand : c.textTertiary),
    );
  }
}

/// Compact passport card for Home (Figma "Passport preview").
class PassportPreviewCard extends StatelessWidget {
  const PassportPreviewCard({super.key, required this.store, required this.onTap});
  final PassportStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final first = store.count == 0;
    final next = store.nextMilestone;
    final latest = store.collected.take(2).toList();
    final title = first
        ? context.tr('Start your passport', 'ابدأ جوازك')
        : context.tr('${store.count} stamps · ${store.regionsStarted} regions',
            '${store.count} أختام · ${store.regionsStarted} مناطق');
    final subtitle = first
        ? context.tr('Your first stamp is one visit away.', 'ختمك الأول على بُعد زيارة واحدة.')
        : next == null
            ? context.tr('Every region you started is complete.', 'اكتملت كل المناطق التي بدأتها.')
            : context.tr(
                '${next.progress.total - next.progress.collected} more completes ${next.region.nameEn}.',
                '${next.progress.total - next.progress.collected} ويكتمل ${next.region.nameAr}.');
    final peek = first
        ? [PassportCatalog.stamp('treasury')!, PassportCatalog.stamp('rum-camp')!]
        : [for (final s in latest) PassportCatalog.stamp(s.stampId)!];

    return Semantics(
      button: true,
      label: '${context.tr('Digital passport', 'الجواز الرقمي')}. $title. $subtitle',
      child: ExcludeSemantics(
        child: Material(
          color: c.ablaqDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: c.accent)),
          elevation: 0,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 10, 14),
              child: Row(
                children: [
                  const PassportSeal(size: 58),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        JsLabel(context.tr('DIGITAL PASSPORT', 'الجواز الرقمي'), role: JsText.caps, color: c.accent),
                        const SizedBox(height: 2),
                        JsLabel(title, role: JsText.title, color: JsColors.limestone, maxLines: 1),
                        const SizedBox(height: 2),
                        JsLabel(subtitle, role: JsText.bodyS, color: const Color(0xFFC3CEC6), maxLines: 2),
                        if (!first) ...[
                          const SizedBox(height: 8),
                          InkProgress(value: store.count / store.total, color: c.accent, track: Colors.white24),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 62,
                    height: 66,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (var i = 0; i < peek.length; i++)
                          PositionedDirectional(
                            start: i * 18.0,
                            top: i * 4.0,
                            child: Transform.rotate(
                              angle: (i == 0 ? -6 : 5) * math.pi / 180,
                              child: Transform.scale(
                                scale: 0.6,
                                alignment: AlignmentDirectional.topStart,
                                child: PassportStampView(
                                  stamp: peek[i],
                                  collected: first ? null : latest[i],
                                  small: true,
                                  tilt: false,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const JsForwardIcon(color: Color(0xFFC3CEC6)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
