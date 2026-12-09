import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/demo/demo_mode.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../missions/screens/sync_status_screen.dart';
import '../data/passport_catalog.dart';
import '../data/passport_repository.dart';
import '../progress/passport_progress.dart';
import '../widgets/passport_widgets.dart';
import 'passport_detail_screens.dart';

// Passport progression UI (Figma page 07 · PROPOSED R1–R7, R10, PX1).
// Values are PROPOSED and the points are a preview calculated on this device
// from verified stamps; every screen says so.

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

String levelName(BuildContext context, ExplorerLevel l) => context.tr(l.nameEn, l.nameAr);

String kindName(BuildContext context, String themeName) => switch (themeName) {
      'heritage' => context.tr('heritage', 'تراث'),
      'nature' => context.tr('nature', 'طبيعة'),
      'adventure' => context.tr('adventure', 'مغامرة'),
      'hidden' => context.tr('hidden gem', 'جوهرة خفية'),
      _ => themeName,
    };

String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

String entryLabel(BuildContext context, PointEntry e) {
  switch (e.source) {
    case PointSource.stamp:
      final s = PassportCatalog.stamp(e.refId);
      final name = s == null ? e.refId : s.name(context);
      return e.pending
          ? context.tr('Visit waiting for verification · $name', 'زيارة بانتظار التحقق · $name')
          : context.tr('Verified visit · $name', 'زيارة مؤكَّدة · $name');
    case PointSource.firstInRegion:
      return context.tr('First stamp in ${PassportCatalog.region(e.refId).nameEn}',
          'أول ختم في ${PassportCatalog.region(e.refId).nameAr}');
    case PointSource.firstOfKind:
      return context.tr('First ${kindName(context, e.refId)} stamp', 'أول ختم ${kindName(context, e.refId)}');
    case PointSource.regionComplete:
      return context.tr('${PassportCatalog.region(e.refId).nameEn} completed', 'اكتملت ${PassportCatalog.region(e.refId).nameAr}');
    case PointSource.challenge:
      final c = PassportChallenges.starter.where((x) => x.id == e.refId).firstOrNull;
      return context.tr('Challenge · ${c?.nameEn ?? e.refId}', 'تحدٍّ · ${c?.nameAr ?? e.refId}');
  }
}

/// "Preview" notice shown wherever points appear.
class ProgressPreviewNote extends StatelessWidget {
  const ProgressPreviewNote({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: c.warningBg, borderRadius: BorderRadius.circular(JsRadius.lg)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.science_outlined, size: 18, color: c.warning),
        const SizedBox(width: 8),
        Expanded(
          child: JsLabel(
            DemoMode.isActive
                ? context.tr(
                    'DEMO: points come from demo stamps saved on this device. Nothing is sent to the server. Values are proposed.',
                    'ديمو: النقاط من أختام تجريبية محفوظة على هذا الجهاز. لا يُرسَل شيء إلى الخادم. القيم مقترحة.',
                  )
                : context.tr(
                    'Points preview: calculated on this device from verified stamps only. Values are proposed and may change before launch.',
                    'معاينة النقاط: تُحسب على هذا الجهاز من الأختام المؤكَّدة فقط. القيم مقترحة وقد تتغيّر قبل الإطلاق.',
                  ),
            role: JsText.bodyS,
            color: c.textSecondary,
          ),
        ),
      ]),
    );
  }
}

// ───────────────────────────────────────────────────── Overview widgets (PX1)

/// Level & points card on the Passport overview.
class LevelCard extends StatelessWidget {
  const LevelCard({super.key, required this.snapshot});
  final ProgressSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final s = snapshot;
    final next = s.nextLevel;
    return Semantics(
      button: true,
      label: context.tr('Level ${s.level.number}, ${s.level.nameEn}, ${s.points} points', 'المستوى ${s.level.number}، ${s.level.nameAr}، ${s.points} نقطة'),
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.borderBrass)),
        child: InkWell(
          borderRadius: BorderRadius.circular(JsRadius.xl),
          onTap: () => _push(context, const LevelPointsScreen()),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.oliveTint, shape: BoxShape.circle),
                  child: JsLabel('${s.level.number}', role: JsText.h3, color: c.textBrand),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    JsLabel(context.tr('Level ${s.level.number} · ${s.level.nameEn}', 'المستوى ${s.level.number} · ${s.level.nameAr}'),
                        role: JsText.title),
                    JsLabel(
                      context.tr('${s.points} points', '${s.points} نقطة') +
                          (DemoMode.isActive ? context.tr(' · DEMO', ' · ديمو') : ''),
                      role: JsText.bodyS,
                      color: c.textSecondary,
                    ),
                  ]),
                ),
                Icon(context.isRtl ? Icons.chevron_left : Icons.chevron_right, color: c.textSecondary),
              ]),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(JsRadius.pill),
                child: LinearProgressIndicator(
                  value: s.levelFraction,
                  minHeight: 8,
                  backgroundColor: c.surfaceAlt,
                  color: c.primary,
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: JsLabel(
                    next == null
                        ? context.tr('Highest level reached', 'وصلت إلى أعلى مستوى')
                        : context.tr('${s.toNextLevel} points to ${next.nameEn}', '${s.toNextLevel} نقطة حتى ${next.nameAr}'),
                    role: JsText.bodyS,
                    color: c.textSecondary,
                  ),
                ),
                if (s.pendingPoints > 0)
                  JsLabel(context.tr('+${s.pendingPoints} pending', '+${s.pendingPoints} بانتظار التحقق'),
                      role: JsText.labelM, color: c.textAccent),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Shown only when visits are waiting for the server.
class PendingVisitsStrip extends StatelessWidget {
  const PendingVisitsStrip({super.key, required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Material(
      color: c.oliveTint,
      borderRadius: BorderRadius.circular(JsRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(JsRadius.lg),
        onTap: () => _push(context, const SyncStatusScreen()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Icon(Icons.schedule, size: 20, color: c.textBrand),
            const SizedBox(width: 10),
            Expanded(
              child: JsLabel(
                count == 1
                    ? context.tr('1 visit is waiting for verification. Its points count once it is official.',
                        'زيارة واحدة بانتظار التحقق. تُحتسب نقاطها عندما تصبح رسمية.')
                    : context.tr('$count visits are waiting for verification. Their points count once they are official.',
                        '$count زيارات بانتظار التحقق. تُحتسب نقاطها عندما تصبح رسمية.'),
                role: JsText.bodyS,
              ),
            ),
            Icon(context.isRtl ? Icons.chevron_left : Icons.chevron_right, color: c.textSecondary),
          ]),
        ),
      ),
    );
  }
}

/// Exactly one suggested next step.
class NextStepCard extends StatelessWidget {
  const NextStepCard({super.key, required this.store, required this.snapshot});
  final PassportStore store;
  final ProgressSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final active = snapshot.activeChallenges.where((x) => x.value > 0).toList()
      ..sort((a, b) => b.fraction.compareTo(a.fraction));
    final milestone = store.nextMilestone;

    late final IconData icon;
    late final String title, body;
    late final VoidCallback onTap;
    if (active.isNotEmpty) {
      final ch = active.first;
      icon = Icons.flag_outlined;
      title = context.tr(ch.challenge.nameEn, ch.challenge.nameAr);
      body = context.tr('${ch.value} of ${ch.challenge.target} · +${ch.challenge.points} points when done',
          '${ch.value} من ${ch.challenge.target} · +${ch.challenge.points} نقطة عند الإكمال');
      onTap = () => _push(context, ChallengeDetailScreen(challengeId: ch.challenge.id));
    } else if (milestone != null) {
      final left = milestone.progress.total - milestone.progress.collected;
      icon = Icons.place_outlined;
      title = context.tr('Complete ${milestone.region.nameEn}', 'أكمل ${milestone.region.nameAr}');
      body = context.tr('$left more ${left == 1 ? 'stamp' : 'stamps'} · +${PointRules.regionComplete} bonus points',
          'تبقّى $left · +${PointRules.regionComplete} نقطة إضافية');
      onTap = () => _push(context, RegionScreen(regionId: milestone.region.id));
    } else {
      final ch = snapshot.activeChallenges.firstOrNull;
      if (ch == null) return const SizedBox.shrink();
      icon = Icons.flag_outlined;
      title = context.tr(ch.challenge.nameEn, ch.challenge.nameAr);
      body = context.tr(ch.challenge.goalEn, ch.challenge.goalAr);
      onTap = () => _push(context, ChallengeDetailScreen(challengeId: ch.challenge.id));
    }
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(JsRadius.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Icon(icon, color: c.textAccent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                JsLabel(context.tr('NEXT STEP', 'الخطوة التالية'), role: JsText.caps, color: c.textTertiary),
                const SizedBox(height: 2),
                JsLabel(title, role: JsText.labelL),
                JsLabel(body, role: JsText.bodyS, color: c.textSecondary),
              ]),
            ),
            Icon(context.isRtl ? Icons.chevron_left : Icons.chevron_right, color: c.textSecondary),
          ]),
        ),
      ),
    );
  }
}

/// Compact challenge card used on the overview and the challenges list.
class ChallengeTile extends StatelessWidget {
  const ChallengeTile({super.key, required this.progress});
  final ChallengeProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final p = progress;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(JsRadius.xl),
        onTap: () => _push(context, ChallengeDetailScreen(challengeId: p.challenge.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(p.completed ? Icons.verified : Icons.flag_outlined, size: 20, color: p.completed ? c.success : c.textAccent),
              const SizedBox(width: 8),
              Expanded(child: JsLabel(context.tr(p.challenge.nameEn, p.challenge.nameAr), role: JsText.labelL)),
              JsLabel('+${p.challenge.points}', role: JsText.labelM, color: c.textAccent),
            ]),
            const SizedBox(height: 6),
            JsLabel(context.tr(p.challenge.goalEn, p.challenge.goalAr), role: JsText.bodyS, color: c.textSecondary),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(JsRadius.pill),
              child: LinearProgressIndicator(value: p.fraction, minHeight: 6, backgroundColor: c.surfaceAlt, color: c.primary),
            ),
            const SizedBox(height: 6),
            JsLabel(
              p.completed
                  ? context.tr('Completed ${_date(p.completedAt!)}', 'اكتمل ${_date(p.completedAt!)}')
                  : context.tr('${p.value} of ${p.challenge.target} verified', '${p.value} من ${p.challenge.target} مؤكَّدة') +
                      (p.pendingValue > p.value ? context.tr(' · ${p.pendingValue - p.value} pending', ' · ${p.pendingValue - p.value} بانتظار التحقق') : ''),
              role: JsText.bodyS,
              color: c.textTertiary,
            ),
          ]),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────── R1 Level & points

class LevelPointsScreen extends StatelessWidget {
  const LevelPointsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = PassportStore.instance;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Level & points', 'المستوى والنقاط')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final s = store.progressSnapshot;
          final ways = _waysToEarn(context, store, s);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              LevelCard(snapshot: s),
              const SizedBox(height: 12),
              const ProgressPreviewNote(),
              const SizedBox(height: 20),
              JsSectionHeader(title: context.tr('Ways to earn next', 'طرق لكسب النقاط التالية')),
              for (final w in ways)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _WayRow(icon: w.$1, text: w.$2, points: w.$3, onTap: w.$4),
                ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _push(context, const PointsHistoryScreen()),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: Text(context.tr('Points history', 'سجل النقاط')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => showHowPointsWork(context),
                    icon: const Icon(Icons.help_outline),
                    label: Text(context.tr('How it works', 'كيف تعمل')),
                  ),
                ),
              ]),
              if (store.canUseDemoTools) ...[
                const SizedBox(height: 16),
                const DemoProgressTools(),
              ],
              const SizedBox(height: 24),
              JsSectionHeader(title: context.tr('Levels', 'المستويات')),
              for (final l in ExplorerLevels.all)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: l.number == s.level.number ? c.oliveTint : c.surface,
                      borderRadius: BorderRadius.circular(JsRadius.lg),
                      border: Border.all(color: c.border),
                    ),
                    child: Row(children: [
                      Icon(s.points >= l.minPoints ? Icons.check_circle : Icons.lock_outline,
                          size: 20, color: s.points >= l.minPoints ? c.textBrand : c.textTertiary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          JsLabel('${l.number} · ${levelName(context, l)}', role: JsText.labelL),
                          JsLabel(context.tr('${l.perkEn} (planned)', '${l.perkAr} (مخطَّط)'), role: JsText.bodyS, color: c.textSecondary),
                        ]),
                      ),
                      JsLabel('${l.minPoints}', role: JsText.labelM, color: c.textSecondary),
                    ]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Up to three concrete, real ways to earn the next points.
  static List<(IconData, String, int, VoidCallback)> _waysToEarn(BuildContext context, PassportStore store, ProgressSnapshot s) {
    final out = <(IconData, String, int, VoidCallback)>[];
    final m = store.nextMilestone;
    if (m != null) {
      out.add((
        Icons.place_outlined,
        context.tr('Finish ${m.region.nameEn}: one more verified stamp', 'أكمل ${m.region.nameAr}: ختم مؤكَّد آخر'),
        PointRules.stamp,
        () => _push(context, RegionScreen(regionId: m.region.id)),
      ));
    }
    final newRegion = PassportCatalog.regions.where((r) => store.progress(r.id).collected == 0).firstOrNull;
    if (newRegion != null) {
      out.add((
        Icons.travel_explore,
        context.tr('Your first stamp in ${newRegion.nameEn}', 'ختمك الأول في ${newRegion.nameAr}'),
        PointRules.stamp + PointRules.firstInRegion,
        () => _push(context, RegionScreen(regionId: newRegion.id)),
      ));
    }
    final ch = s.activeChallenges.firstOrNull;
    if (ch != null) {
      out.add((
        Icons.flag_outlined,
        context.tr(ch.challenge.nameEn, ch.challenge.nameAr),
        ch.challenge.points,
        () => _push(context, ChallengeDetailScreen(challengeId: ch.challenge.id)),
      ));
    }
    return out.take(3).toList();
  }
}

class _WayRow extends StatelessWidget {
  const _WayRow({required this.icon, required this.text, required this.points, required this.onTap});
  final IconData icon;
  final String text;
  final int points;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.lg), side: BorderSide(color: c.border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(JsRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Icon(icon, color: c.textBrand),
            const SizedBox(width: 10),
            Expanded(child: JsLabel(text, role: JsText.bodyM)),
            JsLabel('+$points', role: JsText.labelL, color: c.textAccent),
          ]),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────── R2 Points history

class PointsHistoryScreen extends StatelessWidget {
  const PointsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = PassportStore.instance;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Points history', 'سجل النقاط')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final s = store.progressSnapshot;
          if (s.verifiedEntries.isEmpty && s.pendingEntries.isEmpty) {
            return ListView(padding: const EdgeInsets.all(24), children: [
              const SizedBox(height: 40),
              Icon(Icons.receipt_long_outlined, size: 48, color: c.textTertiary),
              const SizedBox(height: 12),
              JsLabel(context.tr('No points yet', 'لا نقاط بعد'), role: JsText.h3, align: TextAlign.center),
              const SizedBox(height: 6),
              JsLabel(
                context.tr('Your first verified stamp earns 10 points, plus bonuses for a new region and a new kind of place.',
                    'ختمك المؤكَّد الأول يمنحك 10 نقاط، مع مكافأة لمنطقة جديدة ونوع مكان جديد.'),
                role: JsText.bodyM,
                color: c.textSecondary,
                align: TextAlign.center,
              ),
            ]);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              const ProgressPreviewNote(),
              if (s.pendingEntries.isNotEmpty) ...[
                const SizedBox(height: 16),
                JsSectionHeader(title: context.tr('Waiting for verification', 'بانتظار التحقق')),
                for (final e in s.pendingEntries) _EntryRow(entry: e),
              ],
              const SizedBox(height: 16),
              JsSectionHeader(title: context.tr('Verified · ${s.points} points', 'مؤكَّدة · ${s.points} نقطة')),
              for (final e in s.verifiedEntries) _EntryRow(entry: e),
            ],
          );
        },
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});
  final PointEntry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
      child: Row(children: [
        Icon(entry.pending ? Icons.schedule : Icons.verified_outlined, size: 18, color: entry.pending ? c.textTertiary : c.textBrand),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(entryLabel(context, entry), role: JsText.bodyM),
            if (!entry.pending) JsLabel(_date(entry.at), role: JsText.bodyS, color: c.textTertiary),
          ]),
        ),
        JsLabel('+${entry.points}', role: JsText.labelL, color: entry.pending ? c.textTertiary : c.textAccent),
      ]),
    );
  }
}

// ──────────────────────────────────────────────────────── R3 How points work

Future<void> showHowPointsWork(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final c = ctx.js;
        Widget row(String a, String b) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(child: JsLabel(a, role: JsText.bodyM)),
                JsLabel(b, role: JsText.labelL, color: c.textAccent),
              ]),
            );
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              JsLabel(ctx.tr('How points work', 'كيف تعمل النقاط'), role: JsText.h2),
              const SizedBox(height: 8),
              JsLabel(
                ctx.tr('Points reward places you really visited. Only verified visits count, and each one counts once.',
                    'النقاط تكافئ الأماكن التي زرتها فعلاً. تُحتسب الزيارات المؤكَّدة فقط، ولكلٍّ منها مرة واحدة.'),
                role: JsText.bodyM,
                color: c.textSecondary,
              ),
              const SizedBox(height: 12),
              row(ctx.tr('New verified stamp', 'ختم مؤكَّد جديد'), '+${PointRules.stamp}'),
              row(ctx.tr('First stamp in a region', 'أول ختم في منطقة'), '+${PointRules.firstInRegion}'),
              row(ctx.tr('First stamp of a kind (heritage, nature, adventure, hidden gem)', 'أول ختم من نوع (تراث، طبيعة، مغامرة، جوهرة خفية)'), '+${PointRules.firstOfKind}'),
              row(ctx.tr('Every stamp in a region', 'كل أختام المنطقة'), '+${PointRules.regionComplete}'),
              row(ctx.tr('Challenge completed', 'إكمال تحدٍّ'), '+20–30'),
              const SizedBox(height: 12),
              JsLabel(
                ctx.tr(
                  'No points for distance, trip length, money spent, logins or revisits. Visits waiting for verification show as pending and count once they are official. Points are never spent, so your level never goes down.',
                  'لا نقاط على المسافة أو طول الرحلة أو المال المدفوع أو تسجيل الدخول أو تكرار الزيارة. الزيارات بانتظار التحقق تظهر معلّقة وتُحتسب عندما تصبح رسمية. النقاط لا تُصرف، لذلك لا ينخفض مستواك أبدًا.',
                ),
                role: JsText.bodyS,
                color: c.textSecondary,
              ),
              const SizedBox(height: 12),
              const ProgressPreviewNote(),
            ],
          ),
        );
      },
    );

// ──────────────────────────────────────────────────────────── R4 Level reached

class LevelReachedScreen extends StatelessWidget {
  const LevelReachedScreen({super.key, required this.level});
  final ExplorerLevel level;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final next = ExplorerLevels.next(level);
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Spacer(),
            Container(
              width: 120,
              height: 120,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: c.oliveTint, border: Border.all(color: c.borderBrass, width: 3)),
              child: JsLabel('${level.number}', role: JsText.display, color: c.textBrand),
            ),
            const SizedBox(height: 20),
            JsLabel(context.tr('New level', 'مستوى جديد'), role: JsText.caps, color: c.textTertiary),
            const SizedBox(height: 4),
            JsLabel(levelName(context, level), role: JsText.h1, align: TextAlign.center),
            const SizedBox(height: 12),
            JsLabel(context.tr('Unlocks: ${level.perkEn} (planned)', 'يفتح: ${level.perkAr} (مخطَّط)'),
                role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
            if (next != null) ...[
              const SizedBox(height: 8),
              JsLabel(context.tr('Next: ${next.nameEn} at ${next.minPoints} points', 'التالي: ${next.nameAr} عند ${next.minPoints} نقطة'),
                  role: JsText.bodyS, color: c.textTertiary, align: TextAlign.center),
            ],
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.tr('Continue', 'متابعة')),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────── R5 Challenges

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = PassportStore.instance;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Challenges', 'التحديات')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final s = store.progressSnapshot;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              JsLabel(
                context.tr('Goals that take you somewhere new. No deadlines, no streaks. Only verified visits count.',
                    'أهداف تأخذك إلى أماكن جديدة. بلا مواعيد نهائية ولا سلاسل يومية. تُحتسب الزيارات المؤكَّدة فقط.'),
                role: JsText.bodyM,
                color: c.textSecondary,
              ),
              const SizedBox(height: 16),
              JsSectionHeader(title: context.tr('Active', 'النشطة')),
              if (s.activeChallenges.isEmpty)
                JsLabel(context.tr('You have completed every challenge available now. New ones will appear here.',
                    'أكملت كل التحديات المتاحة حاليًا. ستظهر التحديات الجديدة هنا.'), role: JsText.bodyS, color: c.textSecondary),
              for (final p in s.activeChallenges) Padding(padding: const EdgeInsets.only(top: 8), child: ChallengeTile(progress: p)),
              if (s.completedChallenges.isNotEmpty) ...[
                const SizedBox(height: 20),
                JsSectionHeader(title: context.tr('Completed', 'المكتملة')),
                for (final p in s.completedChallenges) Padding(padding: const EdgeInsets.only(top: 8), child: ChallengeTile(progress: p)),
              ],
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────── R6 Challenge detail

class ChallengeDetailScreen extends StatelessWidget {
  const ChallengeDetailScreen({super.key, required this.challengeId});
  final String challengeId;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = PassportStore.instance;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Challenge', 'التحدّي')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final p = store.progressSnapshot.challenges.where((x) => x.challenge.id == challengeId).firstOrNull;
          if (p == null) {
            return Center(child: JsLabel(context.tr('This challenge is no longer available.', 'هذا التحدّي لم يعد متاحًا.')));
          }
          final ch = p.challenge;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              JsLabel(context.tr(ch.nameEn, ch.nameAr), role: JsText.h1),
              const SizedBox(height: 6),
              JsLabel(context.tr(ch.goalEn, ch.goalAr), role: JsText.bodyL, color: c.textSecondary),
              const SizedBox(height: 16),
              ChallengeTile(progress: p),
              const SizedBox(height: 20),
              JsSectionHeader(title: context.tr('Rules', 'القواعد')),
              for (final r in [
                context.tr('Reward: +${ch.points} points, once.', 'المكافأة: +${ch.points} نقطة، مرة واحدة.'),
                context.tr('Only verified visits count. Pending visits show here but complete nothing until they are official.',
                    'تُحتسب الزيارات المؤكَّدة فقط. الزيارات المعلّقة تظهر هنا لكنها لا تُكمل شيئًا حتى تصبح رسمية.'),
                context.tr('No deadline. Completion is automatic — there is nothing to claim.', 'بلا موعد نهائي. الإكمال تلقائي — لا شيء لتطالب به.'),
                context.tr('Stamps you already have count.', 'الأختام التي لديك مسبقًا تُحتسب.'),
              ])
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(padding: const EdgeInsets.only(top: 6), child: Icon(Icons.circle, size: 6, color: c.textSecondary)),
                    const SizedBox(width: 10),
                    Expanded(child: JsLabel(r, role: JsText.bodyM)),
                  ]),
                ),
              const SizedBox(height: 20),
              const ProgressPreviewNote(),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────── R7 Challenge completed

Future<void> showChallengeCompleted(BuildContext context, PassportChallenge ch) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final c = ctx.js;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.verified, size: 56, color: c.success),
              const SizedBox(height: 12),
              JsLabel(ctx.tr('Challenge completed', 'اكتمل التحدّي'), role: JsText.caps, color: c.textTertiary),
              const SizedBox(height: 4),
              JsLabel(ctx.tr(ch.nameEn, ch.nameAr), role: JsText.h2, align: TextAlign.center),
              const SizedBox(height: 6),
              JsLabel(ctx.tr('+${ch.points} points added to your passport.', 'أُضيفت +${ch.points} نقطة إلى جوازك.'),
                  role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('Great', 'رائع'))),
              ),
            ]),
          ),
        );
      },
    );

// ─────────────────────────────────────────────────── R10 Achievement detail

String achievementCriteria(BuildContext context, AchievementProgress a) {
  final t = a.achievement.threshold;
  return switch (a.achievement.rule) {
    AchievementRule.anyStamp => context.tr('Collect your first verified stamp.', 'اجمع ختمك المؤكَّد الأول.'),
    AchievementRule.regionComplete => context.tr('Collect every stamp in one region.', 'اجمع كل أختام منطقة واحدة.'),
    AchievementRule.heritage => context.tr('Collect $t heritage stamps.', 'اجمع $t أختام تراث.'),
    AchievementRule.nature => context.tr('Collect $t nature stamps.', 'اجمع $t أختام طبيعة.'),
    AchievementRule.adventure => context.tr('Collect $t adventure stamps.', 'اجمع $t أختام مغامرة.'),
    AchievementRule.hidden => context.tr('Collect $t hidden gem stamps.', 'اجمع $t أختام جواهر خفية.'),
  };
}

Future<void> showAchievementDetail(BuildContext context, AchievementProgress a) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final c = ctx.js;
        final t = a.achievement.threshold;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AchievementSeal(progress: a, size: 96),
              const SizedBox(height: 12),
              JsLabel(a.achievement.name(ctx), role: JsText.h2, align: TextAlign.center),
              const SizedBox(height: 6),
              JsLabel(achievementCriteria(ctx, a), role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(JsRadius.pill),
                child: LinearProgressIndicator(
                  value: (a.value / t).clamp(0, 1).toDouble(),
                  minHeight: 8,
                  backgroundColor: c.surfaceAlt,
                  color: c.primary,
                ),
              ),
              const SizedBox(height: 6),
              JsLabel(a.earned ? ctx.tr('Earned', 'نِلته') : '${a.value.clamp(0, t)} / $t', role: JsText.bodyS, color: c.textTertiary),
              const SizedBox(height: 10),
              JsLabel(ctx.tr('Achievements are recognition only. They never block a stamp and add no points of their own.',
                  'الإنجازات للتقدير فقط. لا تمنع أي ختم ولا تضيف نقاطًا بحد ذاتها.'), role: JsText.bodyS, color: c.textTertiary, align: TextAlign.center),
            ]),
          ),
        );
      },
    );

// ─────────────────────────────────────── Celebrations shown once per account

/// Remembers which level and challenges the traveller has already seen
/// celebrated, so each celebration appears once.
abstract final class ProgressCelebrations {
  static String _key(String owner) => 'progress_seen_$owner';

  /// Forgets what was celebrated for the current account (demo reset).
  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(PassportStore.ownerKey));
  }

  /// Shows R4 / R7 for anything new since the last visit. On the very first
  /// run it only records the current state (existing progress is not
  /// celebrated retroactively).
  static Future<void> check(BuildContext context, PassportStore store) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _key(PassportStore.ownerKey);
    final s = store.progressSnapshot;
    final done = s.completedChallenges.map((p) => p.challenge.id).toSet();
    final raw = prefs.getString(key);
    await prefs.setString(key, jsonEncode({'level': s.level.number, 'challenges': done.toList()}));
    if (raw == null) return;
    Map<String, Object?> seen;
    try {
      seen = Map<String, Object?>.from(jsonDecode(raw) as Map);
    } on FormatException {
      return;
    }
    final seenLevel = (seen['level'] as num?)?.toInt() ?? s.level.number;
    final seenChallenges = ((seen['challenges'] as List?) ?? const []).cast<String>().toSet();
    if (!context.mounted) return;
    for (final p in s.completedChallenges) {
      if (seenChallenges.contains(p.challenge.id)) continue;
      await showChallengeCompleted(context, p.challenge);
      if (!context.mounted) return;
    }
    if (s.level.number > seenLevel) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LevelReachedScreen(level: s.level)));
    }
  }
}

// ───────────────────────────────────────────────────────── Demo-only tools

/// DEMO ONLY: load sample progress or reset the demo passport, so the whole
/// progression (levels, challenges, celebrations) can be shown without a
/// backend. Hidden outside demo mode.
class DemoProgressTools extends StatelessWidget {
  const DemoProgressTools({super.key});

  Future<void> _load(BuildContext context) async {
    final store = PassportStore.instance;
    await store.loadDemoSample();
    if (context.mounted) await ProgressCelebrations.check(context, store);
  }

  Future<void> _reset(BuildContext context) async {
    final store = PassportStore.instance;
    await store.resetDemo();
    await ProgressCelebrations.reset();
    // Record the empty state so the next sample load celebrates from level 1.
    if (context.mounted) await ProgressCelebrations.check(context, store);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    if (!PassportStore.instance.canUseDemoTools) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(JsRadius.lg),
        border: Border.all(color: c.warning),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JsLabel(context.tr('DEMO TOOLS', 'أدوات الديمو'), role: JsText.caps, color: c.warning),
        const SizedBox(height: 4),
        JsLabel(
          context.tr('Fill the demo passport with 6 sample visits, or start again from an empty passport.',
              'املأ الجواز التجريبي بست زيارات نموذجية، أو ابدأ من جواز فارغ.'),
          role: JsText.bodyS,
          color: c.textSecondary,
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            onPressed: () => _load(context),
            icon: const Icon(Icons.auto_fix_high_outlined),
            label: Text(context.tr('Load sample progress', 'حمّل تقدّمًا تجريبيًا')),
          ),
          TextButton.icon(
            onPressed: () => _reset(context),
            icon: const Icon(Icons.restart_alt),
            label: Text(context.tr('Reset demo passport', 'أعد ضبط الجواز التجريبي')),
          ),
        ]),
      ]),
    );
  }
}
