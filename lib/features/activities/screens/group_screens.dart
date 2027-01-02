import 'package:flutter/material.dart';

import '../../../core/data/live_service.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/day_picker.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/not_active.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/models/money.dart';
import '../../bookings/widgets/booking_widgets.dart' show CountStepper;
import '../../cooks/screens/cook_screens.dart' show askText;
import '../../experience_requests/screens/local_screens.dart' show TravellerRequestsRow;
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../rewards/widgets/reward_widgets.dart' show MenuRow, StateNotice;
import '../data/activity_store.dart';
import '../models/activity.dart';
import 'activity_screens.dart';

// The organiser's side: a local group asks to join, an admin approves it, and
// then it publishes activities, sees who joined and marks who came.

JsBadge reviewBadge(BuildContext context, ReviewState s) => switch (s) {
      ReviewState.pending => JsBadge(context.tr('Being reviewed', 'قيد المراجعة'), tone: JsTone.warning),
      ReviewState.approved => JsBadge(context.tr('Approved', 'معتمد'), tone: JsTone.success),
      ReviewState.rejected => JsBadge(context.tr('Not approved', 'ما انقبل'), tone: JsTone.danger),
      ReviewState.suspended => JsBadge(context.tr('Suspended', 'موقوف'), tone: JsTone.danger),
      ReviewState.cancelled => JsBadge(context.tr('Cancelled', 'ملغي')),
    };

class MyGroupScreen extends StatefulWidget {
  const MyGroupScreen({super.key});

  @override
  State<MyGroupScreen> createState() => _MyGroupScreenState();
}

class _MyGroupScreenState extends State<MyGroupScreen> {
  final _store = ActivityStore.instance;

  @override
  void initState() {
    super.initState();
    _store.loadGroup();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: context.tr('My group', 'قروبي')),
        body: JsReadableWidth(
          child: ListenableBuilder(
            listenable: _store,
            builder: (context, _) => RefreshIndicator(
              onRefresh: _store.loadGroup,
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: _content(context)),
            ),
          ),
        ),
      );

  List<Widget> _content(BuildContext context) {
    final preview = _store.phase == ServicePhase.preview;
    if (!preview && !(_store.live && _store.groupLoaded)) return [ServiceLoadState(store: _store, retry: _store.loadGroup, waiting: true)];
    final g = _store.group;
    if (g == null) return _invite(context, preview);
    final now = DateTime.now();
    final next = [for (final a in g.activities) if (!a.isCancelled && a.ends.isAfter(now)) a]..sort((a, b) => a.starts.compareTo(b.starts));
    final past = [for (final a in g.activities) if (a.isCancelled || !a.ends.isAfter(now)) a];
    Widget tile(Activity a) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ActivityTile(
            activity: a,
            onTap: () => activityPush(context, ManageActivityScreen(activityId: a.id)),
            badge: a.state == ReviewState.approved
                ? JsBadge(context.tr('${a.taken} of ${a.capacity} joined', 'انضم ${a.taken} من ${a.capacity}'), tone: JsTone.success)
                : reviewBadge(context, a.state),
          ),
        );
    return [
      Row(children: [
        JsAvatar(g.name, size: 56),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(bidi(g.name), role: JsText.h2),
            const SizedBox(height: 4),
            reviewBadge(context, g.state),
          ]),
        ),
        if (g.state != ReviewState.suspended)
          IconButton(
            tooltip: context.tr('Edit the group', 'عدّل القروب'),
            onPressed: () => activityPush(context, GroupFormScreen(group: g)),
            icon: const Icon(Icons.edit_outlined),
          ),
      ]),
      const SizedBox(height: 14),
      if (g.state == ReviewState.pending)
        JsNotice(
          tone: JsTone.warning,
          icon: Icons.schedule,
          title: context.tr('JordanSide is checking your group', 'JordanSide بيراجع قروبك'),
          text: context.tr('You get a notification with the answer. Then you can add activities.', 'بيوصلك إشعار بالرد، وبعدها بتقدر تضيف فعالياتك.'),
        ),
      if (g.state == ReviewState.rejected || g.state == ReviewState.suspended)
        JsNotice(
          tone: JsTone.danger,
          icon: Icons.priority_high,
          title: g.state == ReviewState.rejected ? context.tr('The group was not approved', 'القروب ما انقبل') : context.tr('The group is suspended', 'القروب موقوف'),
          text: g.note == null ? null : bidi(g.note!),
          action: g.state == ReviewState.rejected ? context.tr('Edit and send again', 'عدّل وابعث مرة ثانية') : null,
          onAction: g.state == ReviewState.rejected ? () => activityPush(context, GroupFormScreen(group: g)) : null,
        ),
      if (g.state == ReviewState.approved)
        FilledButton.icon(
          onPressed: () => activityPush(context, const ActivityFormScreen()),
          icon: const Icon(Icons.add),
          label: Text(context.tr('New activity', 'فعالية جديدة')),
        ),
      if (g.state == ReviewState.approved) const TravellerRequestsRow(padding: EdgeInsets.only(top: 14)),
      const SizedBox(height: 20),
      JsSectionHeader(title: context.tr('Coming up', 'القادمة')),
      const SizedBox(height: 8),
      if (next.isEmpty) StateNotice(icon: Icons.event_outlined, title: context.tr('No activities yet', 'لسا ما في فعاليات')),
      for (final a in next) tile(a),
      if (past.isNotEmpty) ...[
        const SizedBox(height: 12),
        JsSectionHeader(title: context.tr('Before', 'السابقة')),
        const SizedBox(height: 8),
        for (final a in past) tile(a),
      ],
    ];
  }

  List<Widget> _invite(BuildContext context, bool preview) => [
        if (preview) const NotActiveStrip(),
        JsLabel(context.tr('Bring your group to JordanSide', 'ضمّ قروبك لـ JordanSide'), role: JsText.h2),
        const SizedBox(height: 6),
        JsLabel(
          context.tr('For groups that already organise hikes, trails, camping or evenings.', 'للقروبات اللي بتعمل هايكنج أو مسيرات أو تخييم أو سهرات.'),
          color: context.js.textSecondary,
        ),
        const SizedBox(height: 16),
        for (final (icon, title, text) in [
          (Icons.travel_explore, context.tr('Tourists and locals see your activities', 'السياح وأهل البلد بيشوفوا فعالياتك'), context.tr('Date, meeting point, price and free places.', 'التاريخ ونقطة التجمّع والسعر والأماكن الباقية.')),
          (Icons.checklist, context.tr('Everything in one list', 'كل إشي بقائمة وحدة'), context.tr('Who joined, how many, and who came.', 'مين انضم، كم واحد، ومين أجا.')),
          (Icons.verified_user_outlined, context.tr('Checked first', 'بنراجعها أول'), context.tr('JordanSide checks the group and every activity before people see it.', 'JordanSide بيراجع القروب وكل فعالية قبل ما تظهر للناس.')),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: MenuRow(icon: icon, title: title, subtitle: text, onTap: null, trailing: const SizedBox.shrink()),
          ),
        const SizedBox(height: 10),
        if (_store.live && !_store.signedIn)
          const SignInToUse()
        else
          FilledButton(
            onPressed: () => activityPush(context, const GroupFormScreen()),
            child: Text(context.tr('Register my group', 'سجّل قروبي')),
          ),
      ];
}

InputDecoration _label(String text, {String? helper, String? error}) => InputDecoration(labelText: text, helperText: helper, helperMaxLines: 3, errorText: error, errorMaxLines: 2);

DropdownButtonFormField<JordanTown> _townField(BuildContext context, JordanTown value, ValueChanged<JordanTown> onChanged) => DropdownButtonFormField<JordanTown>(
      initialValue: value,
      isExpanded: true,
      decoration: _label(context.tr('Town', 'المنطقة')),
      items: [for (final t in JordanTown.values) DropdownMenuItem(value: t, child: Text(context.tr(t.nameEn, t.nameAr)))],
      onChanged: (t) {
        if (t != null) onChanged(t);
      },
    );

class GroupFormScreen extends StatefulWidget {
  const GroupFormScreen({super.key, this.group});
  final MyGroup? group;

  @override
  State<GroupFormScreen> createState() => _GroupFormScreenState();
}

class _GroupFormScreenState extends State<GroupFormScreen> {
  late final _name = TextEditingController(text: widget.group?.name);
  late final _about = TextEditingController(text: widget.group?.about);
  late final _phone = TextEditingController(text: widget.group?.phone);
  late final _link = TextEditingController(text: widget.group?.link);
  late final _licence = TextEditingController(text: widget.group?.licence);
  late JordanTown _town = widget.group?.town ?? JordanTown.amman;
  bool _busy = false;

  @override
  void dispose() {
    for (final t in [_name, _about, _phone, _link, _licence]) {
      t.dispose();
    }
    super.dispose();
  }

  /// "instagram.com/x" is fine to type; the server keeps https links only.
  String get _url {
    final t = _link.text.trim();
    return t.isEmpty || t.startsWith('https://') ? t : 'https://${t.replaceFirst(RegExp('^http://'), '')}';
  }

  bool get _linkOk => _url.isEmpty || RegExp(r'^https://[^\s/]+\.[^\s]+$').hasMatch(_url);

  Future<void> _send() async {
    final store = ActivityStore.instance;
    if (!store.live) {
      return showNotActive(context, text: context.tr('Registering a group does not work yet. Nothing was sent.', 'تسجيل القروبات لسا ما بيشتغل. ما انبعث إشي.'));
    }
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final ok = await tryServer(context, () => store.saveGroup(name: _name.text, about: _about.text, town: _town, phone: _phone.text, link: _url, licence: _licence.text));
    if (ok) return navigator.pop();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final ready = _name.text.trim().length >= 3 && _about.text.trim().length >= 20 && phoneLooksRight(_phone.text) && _linkOk && !_busy;
    void changed(String _) => setState(() {});
    return Scaffold(
      backgroundColor: context.js.canvas,
      appBar: JsTopBar(title: widget.group == null ? context.tr('Register my group', 'سجّل قروبي') : context.tr('Edit the group', 'عدّل القروب')),
      bottomNavigationBar: JsCtaBar(children: [FilledButton(onPressed: ready ? _send : null, child: Text(context.tr('Send for review', 'أرسل للمراجعة')))]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
          TextField(controller: _name, maxLength: 60, onChanged: changed, decoration: _label(context.tr('Name of the group', 'اسم القروب'))),
          const SizedBox(height: 8),
          TextField(
            controller: _about,
            maxLength: 600,
            minLines: 3,
            maxLines: 6,
            onChanged: changed,
            decoration: _label(context.tr('About the group', 'عن القروب'), helper: context.tr('What you do and since when. At least 20 letters.', 'شو بتعملوا ومن متى. 20 حرف على الأقل.')),
          ),
          const SizedBox(height: 12),
          _townField(context, _town, (t) => setState(() => _town = t)),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 16,
            onChanged: changed,
            decoration: _label(context.tr('Phone of the group', 'تلفون القروب'), helper: context.tr('Seen by JordanSide and by people who joined.', 'بشوفه JordanSide واللي انضموا بس.')),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _link,
            keyboardType: TextInputType.url,
            maxLength: 190,
            onChanged: changed,
            decoration: _label(context.tr('Your page (optional)', 'صفحتكم (اختياري)'),
                helper: context.tr('Instagram, Facebook or a website. It helps us check the group.', 'إنستغرام أو فيسبوك أو موقع. بيساعدنا نتأكد من القروب.'),
                error: _linkOk ? null : context.tr('Check the link', 'تأكد من الرابط')),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _licence,
            maxLength: 80,
            decoration: _label(context.tr('Licence or registration (optional)', 'ترخيص أو رقم تسجيل (اختياري)'), helper: context.tr('Only JordanSide sees it.', 'بس JordanSide بيشوفه.')),
          ),
          if (widget.group?.state == ReviewState.approved) ...[
            const SizedBox(height: 10),
            JsNotice(
              tone: JsTone.warning,
              title: context.tr('Some changes are checked again', 'في تعديلات بتنراجع من جديد'),
              text: context.tr('A new name, description, page or licence hides your activities until JordanSide approves it.', 'تغيير الاسم أو الوصف أو الصفحة أو الترخيص بيخفي فعالياتكم لحد ما JordanSide يوافق.'),
            ),
          ],
        ]),
      ),
    );
  }
}

/// New activity, or changing one.
class ActivityFormScreen extends StatefulWidget {
  const ActivityFormScreen({super.key, this.activity});
  final Activity? activity;

  @override
  State<ActivityFormScreen> createState() => _ActivityFormScreenState();
}

class _ActivityFormScreenState extends State<ActivityFormScreen> {
  late final _a = widget.activity;
  late ActivityKind _kind = _a?.kind ?? ActivityKind.hike;
  late final _title = TextEditingController(text: _a?.titleEn);
  late final _about = TextEditingController(text: _a?.aboutEn);
  late final _meeting = TextEditingController(text: _a?.meetingEn);
  late final _bring = TextEditingController(text: _a?.bring);
  late final _price = TextEditingController(text: _a == null || _a.price.fils == 0 ? '' : _a.price.amount);
  late final _km = TextEditingController(text: _a?.distanceKm?.toString());
  late final _age = TextEditingController(text: _a?.minAge?.toString());
  late JordanTown _town = _a?.town ?? ActivityStore.instance.group?.town ?? JordanTown.amman;
  late Difficulty? _difficulty = _a?.difficulty;
  late int _capacity = _a?.capacity ?? 15;
  late DateTime _starts, _ends;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _starts = _a?.starts ?? DateTime(now.year, now.month, now.day + 7, 8);
    _ends = _a?.ends ?? _starts.add(const Duration(hours: 4));
  }

  @override
  void dispose() {
    for (final t in [_title, _about, _meeting, _bring, _price, _km, _age]) {
      t.dispose();
    }
    super.dispose();
  }

  bool get _moves => _kind == ActivityKind.hike || _kind == ActivityKind.walk || _kind == ActivityKind.bike;

  static double? _number(String t) => double.tryParse(t.trim().replaceAll(',', '.'));

  /// Null when it is not a price from 0 to 500.
  Jod? get _jod {
    if (_price.text.trim().isEmpty) return Jod.zero;
    final v = _number(_price.text);
    return v == null || v < 0 || v > 500 ? null : Jod.fils((v * 1000).round());
  }

  bool get _kmOk => _km.text.trim().isEmpty || ((_number(_km.text) ?? 0) > 0 && _number(_km.text)! <= 300);
  bool get _ageOk => _age.text.trim().isEmpty || ((int.tryParse(_age.text.trim()) ?? 0) >= 1 && int.parse(_age.text.trim()) <= 21);

  String? _timeProblem(BuildContext context) {
    if (!_starts.isAfter(DateTime.now())) return context.tr('Choose a time that has not passed.', 'اختر وقت لسا ما مضى.');
    if (!_ends.isAfter(_starts)) return context.tr('It must end after it starts.', 'لازم تنتهي بعد ما تبدأ.');
    if (_ends.difference(_starts) > const Duration(days: 10)) return context.tr('Ten days is the longest.', 'أكثر إشي 10 أيام.');
    return null;
  }

  Future<DateTime?> _pick(DateTime initial) async {
    final now = DateTime.now();
    final first = DateUtils.dateOnly(now);
    final d = await pickDay(context: context, initialDate: initial.isBefore(first) ? first : initial, firstDate: first, lastDate: first.add(const Duration(days: 370)));
    if (d == null || !mounted) return null;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
    return t == null ? null : DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final ok = await tryServer(
      context,
      () => ActivityStore.instance.save(
        id: _a?.id,
        kind: _kind,
        title: _title.text,
        about: _about.text,
        town: _town,
        meeting: _meeting.text,
        starts: _starts,
        ends: _ends,
        capacity: _capacity,
        price: _jod!,
        difficulty: _moves ? _difficulty : null,
        distanceKm: _moves ? _number(_km.text) : null,
        minAge: int.tryParse(_age.text.trim()),
        bring: _bring.text,
      ),
    );
    if (ok) return navigator.pop();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final time = _timeProblem(context);
    final ready = !_busy &&
        time == null &&
        _jod != null &&
        (!_moves || _kmOk) &&
        _ageOk &&
        _title.text.trim().length >= 4 &&
        _about.text.trim().length >= 10 &&
        _meeting.text.trim().length >= 3;
    void changed(String _) => setState(() {});
    return Scaffold(
      backgroundColor: context.js.canvas,
      appBar: JsTopBar(title: _a == null ? context.tr('New activity', 'فعالية جديدة') : context.tr('Change the activity', 'عدّل الفعالية')),
      bottomNavigationBar: JsCtaBar(children: [FilledButton(onPressed: ready ? _send : null, child: Text(context.tr('Send for review', 'أرسل للمراجعة')))]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in ActivityKind.values) JsChip(label: context.tr(k.nameEn, k.nameAr), selected: _kind == k, onTap: () => setState(() => _kind = k)),
          ]),
          const SizedBox(height: 14),
          TextField(key: const ValueKey('activity-title'), controller: _title, maxLength: 80, onChanged: changed, decoration: _label(context.tr('Title', 'العنوان'))),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('activity-about'),
            controller: _about,
            maxLength: 1000,
            minLines: 3,
            maxLines: 8,
            onChanged: changed,
            decoration: _label(context.tr('What happens', 'شو رح يصير'), helper: context.tr('The plan of the day, what is included and what is not.', 'برنامج اليوم، وشو مشمول وشو لأ.')),
          ),
          const SizedBox(height: 12),
          _townField(context, _town, (t) => setState(() => _town = t)),
          const SizedBox(height: 14),
          TextField(key: const ValueKey('activity-meeting'), controller: _meeting, maxLength: 160, onChanged: changed, decoration: _label(context.tr('Meeting point', 'نقطة التجمّع'))),
          const SizedBox(height: 8),
          MenuRow(
            icon: Icons.play_circle_outline,
            title: context.tr('Starts', 'بتبدأ'),
            subtitle: jsDate(context, _starts, time: true),
            onTap: () async {
              final d = await _pick(_starts);
              if (d != null) {
                setState(() {
                  final length = _ends.difference(_starts);
                  _starts = d;
                  _ends = d.add(length);
                });
              }
            },
          ),
          const SizedBox(height: 8),
          MenuRow(
            icon: Icons.stop_circle_outlined,
            title: context.tr('Ends', 'بتنتهي'),
            subtitle: jsDate(context, _ends, time: true),
            onTap: () async {
              final d = await _pick(_ends);
              if (d != null) setState(() => _ends = d);
            },
          ),
          if (time != null) ...[const SizedBox(height: 6), JsLabel(time, role: JsText.bodyS, color: context.js.danger)],
          const SizedBox(height: 12),
          JsCard(
            child: Row(children: [
              Expanded(child: JsLabel(context.tr('Places', 'عدد الأماكن'), role: JsText.labelL)),
              CountStepper(value: _capacity, min: 2, max: 200, onChanged: (v) => setState(() => _capacity = v)),
            ]),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: changed,
            decoration: _label(context.tr('Price per person (JOD)', 'السعر للشخص (د.أ)'),
                helper: context.tr('Leave it empty when it is free. People pay you directly.', 'خليه فاضي إذا مجاني. الناس بتدفعلكم مباشرة.'),
                error: _jod == null ? context.tr('From 0 to 500', 'من 0 إلى 500') : null),
          ),
          if (_moves) ...[
            const SizedBox(height: 16),
            JsLabel(context.tr('Difficulty', 'الصعوبة'), role: JsText.title),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final d in Difficulty.values)
                JsChip(label: context.tr(d.nameEn, d.nameAr), selected: _difficulty == d, onTap: () => setState(() => _difficulty = _difficulty == d ? null : d)),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: _km,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: changed,
              decoration: _label(context.tr('Distance in km (optional)', 'المسافة بالكيلو (اختياري)'), error: _kmOk ? null : context.tr('From 0.1 to 300', 'من 0.1 إلى 300')),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _age,
            keyboardType: TextInputType.number,
            onChanged: changed,
            decoration: _label(context.tr('Youngest age (optional)', 'أصغر عمر (اختياري)'), error: _ageOk ? null : context.tr('From 1 to 21', 'من 1 إلى 21')),
          ),
          const SizedBox(height: 12),
          TextField(controller: _bring, maxLength: 300, maxLines: 2, decoration: _label(context.tr('What to bring (optional)', 'شو يجيبوا معهم (اختياري)'))),
          const SizedBox(height: 6),
          JsNotice(
            title: context.tr('Checked before people see it', 'بنراجعها قبل ما تظهر للناس'),
            text: _a == null
                ? context.tr('You get a notification when it is approved.', 'بيوصلك إشعار لما تنقبل.')
                : context.tr('A change hides it until it is approved again. People who joined keep their places.', 'التعديل بيخفيها لحد ما تنقبل من جديد. اللي انضموا أماكنهم محفوظة.'),
          ),
        ]),
      ),
    );
  }
}

/// One activity for its organiser: who joined, who came, change, cancel.
class ManageActivityScreen extends StatefulWidget {
  const ManageActivityScreen({super.key, required this.activityId});
  final String activityId;

  @override
  State<ManageActivityScreen> createState() => _ManageActivityScreenState();
}

class _ManageActivityScreenState extends State<ManageActivityScreen> {
  final _store = ActivityStore.instance;
  List<Participant>? _people;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final people = await _store.people(widget.activityId);
      if (mounted) {
        setState(() {
          _people = people;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _mark(Participant p, bool came) async {
    if (await tryServer(context, () => _store.markAttendance(widget.activityId, p.userId, came))) await _load();
  }

  Future<void> _cancel(Activity a) async {
    final reason = await askText(context, title: context.tr('Why is it cancelled? People who joined will read it.', 'ليش انلغت؟ اللي انضموا رح يقرؤوا السبب.'), action: context.tr('Cancel the activity', 'الغِ الفعالية'));
    if (reason != null && mounted) await tryServer(context, () => _store.cancel(a.id, reason));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final c = context.js;
          final a = _store.group?.activities.where((x) => x.id == widget.activityId).firstOrNull;
          if (a == null) return Scaffold(appBar: JsTopBar(title: context.tr('Activity', 'الفعالية')), body: const SizedBox.shrink());
          final now = DateTime.now();
          final started = !a.starts.isAfter(now);
          final canMark = started && a.state == ReviewState.approved && now.isBefore(a.ends.add(const Duration(days: 7)));
          final people = _people ?? const <Participant>[];
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: context.tr('Manage the activity', 'إدارة الفعالية')),
            body: JsReadableWidth(
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                  Align(alignment: AlignmentDirectional.centerStart, child: reviewBadge(context, a.state)),
                  const SizedBox(height: 8),
                  JsLabel(a.titleEn, role: JsText.h2),
                  JsLabel(activityTime(context, a), color: c.textSecondary),
                  JsLabel('${context.tr(a.town.nameEn, a.town.nameAr)} · ${bidi(a.meetingEn)} · ${priceText(context, a)}', role: JsText.bodyS, color: c.textSecondary),
                  if ((a.reviewNote ?? a.cancelReason ?? '').isNotEmpty) ...[
                    const SizedBox(height: 12),
                    JsNotice(
                      tone: JsTone.warning,
                      title: a.isCancelled ? context.tr('Reason', 'السبب') : context.tr('Note from JordanSide', 'ملاحظة من JordanSide'),
                      text: bidi(a.isCancelled ? a.cancelReason ?? '' : a.reviewNote!),
                    ),
                  ],
                  const SizedBox(height: 18),
                  JsSectionHeader(title: context.tr('Who joined · ${a.taken} of ${a.capacity}', 'مين انضم · ${a.taken} من ${a.capacity}')),
                  const SizedBox(height: 8),
                  if (_error != null)
                    BackendErrorNotice(error: _error!, onRetry: _load)
                  else if (_people == null)
                    const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
                  else if (people.isEmpty)
                    StateNotice(icon: Icons.group_outlined, title: context.tr('Nobody has joined yet', 'لسا ما حدا انضم')),
                  if (people.isNotEmpty) ...[
                    if (!canMark && !started && a.state == ReviewState.approved) ...[
                      JsLabel(context.tr('Once it starts, mark who came.', 'لما تبدأ، سجّل مين أجا.'), role: JsText.bodyS, color: c.textSecondary),
                      const SizedBox(height: 8),
                    ],
                    for (final p in people)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: JsCard(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: JsLabel(bidi(p.name), role: JsText.labelL)),
                              JsLabel(context.tr(p.people == 1 ? '1 person' : '${p.people} people', arCount(p.people, one: 'شخص واحد', two: 'شخصين', few: 'أشخاص', many: 'شخص')), role: JsText.bodyS, color: c.textSecondary),
                            ]),
                            if (p.phone != null) JsLabel(bidi(p.phone!), role: JsText.bodyS, color: c.textSecondary),
                            if (canMark) ...[
                              const SizedBox(height: 8),
                              Wrap(spacing: 8, children: [
                                JsChip(label: context.tr('Came', 'أجا'), selected: p.attended == true, onTap: () => _mark(p, true)),
                                JsChip(label: context.tr('Did not come', 'ما أجا'), selected: p.attended == false, onTap: () => _mark(p, false)),
                              ]),
                            ] else if (p.attended != null)
                              JsLabel(p.attended! ? context.tr('Came', 'أجا') : context.tr('Did not come', 'ما أجا'), role: JsText.bodyS, color: c.textSecondary),
                          ]),
                        ),
                      ),
                  ],
                  if (!started && !a.isCancelled) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => activityPush(context, ActivityFormScreen(activity: a)),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(context.tr('Change it', 'عدّلها')),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: c.danger, side: BorderSide(color: c.danger)),
                      onPressed: () => _cancel(a),
                      child: Text(context.tr('Cancel the activity', 'الغِ الفعالية')),
                    ),
                  ],
                ]),
              ),
            ),
          );
        },
      );
}
