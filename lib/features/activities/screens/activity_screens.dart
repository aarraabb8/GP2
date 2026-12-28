import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/data/live_service.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/not_active.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/widgets/booking_widgets.dart' show CountStepper, jod;
import '../../cooks/screens/cook_screens.dart' show askText;
import '../../emergency/trip_safety.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../rewards/widgets/reward_widgets.dart' show MenuRow, StateNotice;
import '../data/activity_store.dart';
import '../models/activity.dart';
import 'group_screens.dart';

// Hikes, trails, camps and evenings that local groups organise. The group is
// approved by an admin, and so is every activity, before anyone sees it.

void activityPush(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

String priceText(BuildContext context, Activity a) => a.price.fils == 0 ? context.tr('Free', 'مجاني') : jod(context, a.price);

String placesLeft(BuildContext context, Activity a) => a.left == 0
    ? context.tr('Full', 'مكتمل')
    : context.tr(a.left == 1 ? '1 place left' : '${a.left} places left', arCount(a.left, one: 'باقي مكان واحد', two: 'باقي مكانين', few: 'أماكن باقية', many: 'مكان باقي'));

/// "Sat 3 Jan, 08:00 to 13:00", with the second date when it is another day.
String activityTime(BuildContext context, Activity a) {
  String clock(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  final end = DateUtils.isSameDay(a.starts, a.ends) ? clock(a.ends) : jsDate(context, a.ends, time: true);
  return '${jsDate(context, a.starts, time: true)} ${context.tr('to', 'إلى')} $end';
}

/// An activity in a list.
class ActivityTile extends StatelessWidget {
  const ActivityTile({super.key, required this.activity, this.badge, this.onTap});
  final Activity activity;
  final Widget? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final a = activity;
    return JsCard(
      onTap: onTap ?? () => activityPush(context, ActivityScreen(activityId: a.id)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
          child: Icon(a.kind.icon, color: c.textBrand),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(context.tr(a.titleEn, a.titleAr), role: JsText.title, maxLines: 2),
            JsLabel('${jsDate(context, a.starts, time: true)} · ${context.tr(a.town.nameEn, a.town.nameAr)}', role: JsText.bodyS, color: c.textSecondary),
            JsLabel(bidi(context.tr(a.group.nameEn, a.group.nameAr)), role: JsText.bodyS, color: c.textTertiary),
            const SizedBox(height: 6),
            badge ?? JsBadge(placesLeft(context, a), tone: a.left == 0 ? JsTone.neutral : JsTone.success),
          ]),
        ),
        const SizedBox(width: 8),
        JsLabel(priceText(context, a), role: JsText.labelL, color: c.textAccent),
      ]),
    );
  }
}

class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  final _store = ActivityStore.instance;
  ActivityKind? _kind;
  JordanTown? _town;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Activities', 'الفعاليات')),
      body: JsReadableWidth(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final all = _store.open;
            final list = [for (final a in all) if ((_kind == null || a.kind == _kind) && (_town == null || a.town == _town)) a];
            final towns = {for (final a in all) a.town, if (_town != null) _town!}.toList()..sort((a, b) => a.index.compareTo(b.index));
            return RefreshIndicator(
              onRefresh: _store.ensureLoaded,
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                if (_store.phase == ServicePhase.preview)
                  NotActiveStrip(text: context.tr('These activities and the group are samples.', 'هالفعاليات والقروب تجريبيين.')),
                JsLabel(
                  context.tr('Go out with people who know the place: hikes, trails, camping and evenings.', 'اطلع مع ناس بتعرف المكان: هايكنج ومسيرات وتخييم وسهرات.'),
                  color: c.textSecondary,
                ),
                const SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  JsChip(label: context.tr('All', 'الكل'), selected: _kind == null, onTap: () => setState(() => _kind = null)),
                  for (final k in ActivityKind.values)
                    JsChip(label: context.tr(k.nameEn, k.nameAr), selected: _kind == k, onTap: () => setState(() => _kind = _kind == k ? null : k)),
                ]),
                if (towns.length > 1) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<JordanTown?>(
                    initialValue: _town,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: context.tr('Where', 'وين')),
                    items: [
                      DropdownMenuItem(child: Text(context.tr('All of Jordan', 'كل الأردن'))),
                      for (final t in towns) DropdownMenuItem(value: t, child: Text(context.tr(t.nameEn, t.nameAr))),
                    ],
                    onChanged: (t) => setState(() => _town = t),
                  ),
                ],
                const SizedBox(height: 16),
                ServiceLoadState(store: _store, retry: _store.ensureLoaded),
                if (list.isEmpty && (_store.live || all.isNotEmpty))
                  StateNotice(
                    icon: Icons.hiking,
                    title: all.isEmpty ? context.tr('No activities yet', 'لسا ما في فعاليات') : context.tr('Nothing here with this choice', 'ما في إشي بهالاختيار'),
                    text: all.isEmpty ? context.tr('Activities of local groups will show here.', 'فعاليات القروبات المحلية بتظهر هون.') : null,
                  ),
                for (final a in list) Padding(padding: const EdgeInsets.only(bottom: 10), child: ActivityTile(activity: a)),
                const SizedBox(height: 8),
                MenuRow(
                  icon: Icons.groups_2_outlined,
                  title: context.tr('Do you run a group?', 'عندك قروب؟'),
                  subtitle: context.tr('Show your activities here and keep them organised', 'اعرض فعالياتك هون ورتّبها من مكان واحد'),
                  onTap: () => activityPush(context, const MyGroupScreen()),
                ),
              ]),
            );
          },
        ),
      ),
    );
  }
}

/// One activity: what it is, who organises it, and joining.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, required this.activityId});
  final String activityId;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final _store = ActivityStore.instance;
  final _phone = TextEditingController();
  int _people = 1;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
    _phone.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() step, String done) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await tryServer(context, step);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) messenger.showSnackBar(SnackBar(content: Text(done)));
  }

  Future<void> _leave(Activity a) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ctx.tr('Leave this activity?', 'بدك تنسحب من الفعالية؟')),
        content: Text(ctx.tr('Your places open for other people and the group is told.', 'أماكنكم بتفتح لغيركم وبنخبّر القروب.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Stay', 'خليني'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Leave', 'انسحب'))),
        ],
      ),
    );
    if (yes == true && mounted) await _run(() => _store.leave(a.id), context.tr('You left the activity.', 'انسحبت من الفعالية.'));
  }

  Future<void> _report(Activity a) async {
    final text = await askText(context, title: context.tr('What went wrong?', 'شو صار غلط؟'), action: context.tr('Report', 'بلّغ'));
    if (text != null && mounted) await _run(() => _store.report(a.id, text), context.tr('Your report was sent to JordanSide.', 'بلاغك وصل لـ JordanSide.'));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final c = context.js;
          final a = _store.byId(widget.activityId);
          if (a == null) {
            return Scaffold(
              backgroundColor: c.canvas,
              appBar: JsTopBar(title: context.tr('Activity', 'الفعالية')),
              body: _store.live
                  ? StateNotice(icon: Icons.event_busy_outlined, title: context.tr('This activity is no longer open', 'هالفعالية ما عادت مفتوحة'))
                  : ListView(padding: const EdgeInsets.all(20), children: [ServiceLoadState(store: _store, retry: _store.ensureLoaded)]),
            );
          }
          final started = !a.starts.isAfter(DateTime.now());
          final joined = a.people > 0;
          final mine = _store.isMine(a.id);
          final guest = _store.live && !_store.signedIn;
          final canJoin = !joined && !mine && !started && a.state == ReviewState.approved && a.left > 0;
          final people = _people.clamp(1, a.left < 1 ? 1 : (a.left > 10 ? 10 : a.left));
          final phoneOk = _phone.text.trim().isEmpty || phoneLooksRight(_phone.text);
          final group = context.tr(a.group.nameEn, a.group.nameAr);
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: context.tr(a.kind.nameEn, a.kind.nameAr)),
            bottomNavigationBar: !canJoin
                ? null
                : JsCtaBar(children: [
                    FilledButton(
                      onPressed: _busy || guest || !phoneOk
                          ? null
                          : a.sample
                              ? () => showNotActive(context, text: context.tr('Joining does not work yet. Nothing was sent.', 'الانضمام لسا ما بيشتغل. ما انبعث إشي.'))
                              : () => _run(() => _store.join(a.id, people: people, phone: _phone.text), context.tr('You are in. See you there!', 'صرت مشترك. بنشوفك هناك!')),
                      child: Text(a.price.fils == 0
                          ? context.tr('Join', 'انضم')
                          : context.tr('Join · ${jod(context, a.price * people)}', 'انضم · ${jod(context, a.price * people)}')),
                    ),
                  ]),
            body: JsReadableWidth(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                if (a.sample) const NotActiveStrip(),
                JsLabel(context.tr(a.titleEn, a.titleAr), role: JsText.h1),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: a.isCancelled
                      ? JsBadge(context.tr('Cancelled', 'ملغية'), tone: JsTone.danger)
                      : joined
                          ? JsBadge(context.tr('You joined', 'أنت مشترك'), tone: JsTone.success)
                          : JsBadge(placesLeft(context, a), tone: a.left == 0 ? JsTone.neutral : JsTone.success),
                ),
                const SizedBox(height: 14),
                if (a.isCancelled) ...[
                  JsNotice(
                    tone: JsTone.danger,
                    icon: Icons.event_busy_outlined,
                    title: context.tr('The group cancelled this activity', 'القروب لغى هالفعالية'),
                    text: a.cancelReason == null ? null : bidi(a.cancelReason!),
                  ),
                  const SizedBox(height: 14),
                ],
                if (joined && !a.isCancelled) ...[
                  JsNotice(
                    tone: JsTone.success,
                    icon: Icons.check_circle_outline,
                    title: a.attended == true
                        ? context.tr('The group marked you present', 'القروب سجّل حضورك')
                        : a.attended == false
                            ? context.tr('The group marked that you did not come', 'القروب سجّل إنك ما أجيت')
                            : context.tr('Places for ${a.people} are kept', 'محجوز ${arCount(a.people, one: 'مكان واحد', two: 'مكانين', few: 'أماكن', many: 'مكان')}'),
                    text: a.contactPhone == null ? null : context.tr('Phone of the group: ${a.contactPhone}', 'تلفون القروب: ${bidi(a.contactPhone!)}'),
                  ),
                  const SizedBox(height: 14),
                  if (a.ends.isAfter(DateTime.now())) ...[
                    TripSafetyButton(
                      trip: TripToShare(title: context.tr(a.titleEn, a.titleAr), when: activityTime(context, a), withWhom: group, place: context.tr(a.meetingEn, a.meetingAr)),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
                JsLabel(bidi(context.tr(a.aboutEn, a.aboutAr))),
                const SizedBox(height: 16),
                JsCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(children: [
                    JsKeyValue(context.tr('When', 'متى'), activityTime(context, a)),
                    JsKeyValue(context.tr('Town', 'المنطقة'), context.tr(a.town.nameEn, a.town.nameAr)),
                    JsKeyValue(context.tr('Meet at', 'التجمّع'), bidi(context.tr(a.meetingEn, a.meetingAr))),
                    if (a.difficulty != null) JsKeyValue(context.tr('Difficulty', 'الصعوبة'), context.tr(a.difficulty!.nameEn, a.difficulty!.nameAr)),
                    if (a.distanceKm != null)
                      JsKeyValue(context.tr('Distance', 'المسافة'), context.tr('${_km(a.distanceKm!)} km', '${_km(a.distanceKm!)} كم')),
                    if (a.minAge != null) JsKeyValue(context.tr('Age', 'العمر'), context.tr('${a.minAge} and over', '${a.minAge} وفوق')),
                    if (a.bring.isNotEmpty) JsKeyValue(context.tr('Bring', 'جيب معك'), bidi(a.bring)),
                    JsKeyValue(context.tr('Price per person', 'السعر للشخص'), priceText(context, a), divider: false),
                  ]),
                ),
                const SizedBox(height: 16),
                JsSectionHeader(title: context.tr('Organised by', 'المنظّم')),
                const SizedBox(height: 8),
                JsCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      JsAvatar(group),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          JsLabel(bidi(group), role: JsText.title),
                          if (!isTestId(a.group.id)) JsLabel(
                            a.sample ? context.tr('Sample', 'تجريبي') : context.tr('Approved by JordanSide', 'معتمد من JordanSide'),
                            role: JsText.bodyS,
                            color: c.textSecondary,
                          ),
                        ]),
                      ),
                    ]),
                    if (a.group.about.isNotEmpty) ...[const SizedBox(height: 10), JsLabel(bidi(a.group.about))],
                    if (a.group.done > 0) ...[
                      const SizedBox(height: 6),
                      JsLabel(
                        context.tr('Activities finished here: ${a.group.done}', 'فعاليات تمّت من خلالنا: ${a.group.done}'),
                        role: JsText.bodyS,
                        color: c.textSecondary,
                      ),
                    ],
                    if (a.group.link != null)
                      TextButton.icon(
                        onPressed: () => launchUrl(Uri.parse(a.group.link!), mode: LaunchMode.externalApplication),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: Text(context.tr('Page of the group', 'صفحة القروب')),
                      ),
                  ]),
                ),
                if (canJoin) ...[
                  const SizedBox(height: 16),
                  if (guest)
                    const SignInToUse()
                  else ...[
                    JsCard(
                      child: Row(children: [
                        Expanded(child: JsLabel(context.tr('How many of you?', 'كم واحد أنتم؟'), role: JsText.labelL)),
                        CountStepper(value: people, min: 1, max: a.left > 10 ? 10 : a.left, onChanged: (v) => setState(() => _people = v)),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    PhoneField(controller: _phone, helper: context.tr('Optional. Only the group sees it.', 'اختياري. بس القروب بشوفه.')),
                    if (!phoneOk) JsLabel(context.tr('Check the phone number.', 'تأكد من رقم التلفون.'), role: JsText.bodyS, color: c.danger),
                  ],
                ],
                if (a.price.fils > 0 && !started && !a.isCancelled) ...[const SizedBox(height: 12), PayDirectNotice(who: group)],
                if (mine) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => activityPush(context, ManageActivityScreen(activityId: a.id)),
                    child: Text(context.tr('Manage this activity', 'إدارة الفعالية')),
                  ),
                ],
                if (joined && !started && !a.isCancelled) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(onPressed: _busy ? null : () => _leave(a), child: Text(context.tr('Leave the activity', 'انسحب من الفعالية'))),
                ],
                if (joined && !a.reported) ...[
                  const SizedBox(height: 8),
                  TextButton(onPressed: _busy ? null : () => _report(a), child: Text(context.tr('Report a problem', 'بلّغ عن مشكلة'))),
                ],
                if (a.reported) ...[
                  const SizedBox(height: 12),
                  JsNotice(tone: JsTone.neutral, icon: Icons.report_outlined, title: context.tr('You reported a problem', 'بلّغت عن مشكلة'), text: context.tr('JordanSide answers in your notifications.', 'رد JordanSide بيوصلك بالإشعارات.')),
                ],
              ]),
            ),
          );
        },
      );
}

String _km(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
