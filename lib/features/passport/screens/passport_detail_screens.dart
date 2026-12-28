import 'package:flutter/material.dart';

import '../../../core/data/backend.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../discover/models/place_data.dart';
import '../../discover/screens/place_details_screen.dart';
import '../../missions/data/mission_catalog.dart';
import '../../missions/models/discovery_point.dart';
import '../../missions/models/mission_visit.dart';
import '../../missions/screens/discovery_map_screen.dart';
import '../../missions/screens/mission_camera_screen.dart';
import '../../missions/screens/mission_visit_screen.dart';
import '../../missions/screens/sync_status_screen.dart';
import '../../missions/services/mission_visit_store.dart';
import '../../missions/widgets/mission_widgets.dart';
import '../data/passport_catalog.dart';
import '../data/passport_repository.dart';
import '../data/supabase_passport_repository.dart';
import '../models/passport_models.dart';
import 'progress_screens.dart';
import '../../rewards/data/rewards_store.dart';
import '../../rewards/widgets/reward_widgets.dart';
import '../widgets/passport_widgets.dart';

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

Widget _card(BuildContext context, Widget child, {EdgeInsets padding = const EdgeInsets.all(16), Color? color}) =>
    Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.js.surface,
        borderRadius: BorderRadius.circular(16),
        border: color == null ? Border.all(color: context.js.border) : null,
      ),
      child: child,
    );

// ─────────────────────────────────────────────────────────────── Region page
/// One region collection (Figma P2).
class RegionScreen extends StatelessWidget {
  const RegionScreen({super.key, required this.regionId});
  final String regionId;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = PassportStore.instance;
    final region = PassportCatalog.region(regionId);
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: region.name(context)),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final p = store.progress(regionId);
          final stamps = PassportCatalog.stampsIn(regionId);
          final pendingIds = stamps
              .where((s) => !store.isCollected(s.id) && store.missionStatus(s.id) == MissionStampStatus.pending)
              .map((s) => s.id)
              .toSet();
          final next = stamps.where((s) => !store.isCollected(s.id) && !pendingIds.contains(s.id)).firstOrNull;
          final ink = region.ink(context);
          final shown = p.collected + pendingIds.length;
          // "More of Jordan" has points but no single map that shows them.
          final hasPoints = MissionCatalog.region(regionId) != null && MissionCatalog.pointsIn(regionId).isNotEmpty;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ink.withValues(alpha: 0.6)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: JsLabel(context.tr('${region.nameEn} Collection', 'مجموعة ${region.nameAr}'),
                          role: JsText.h2, color: ink),
                    ),
                    JsLabel('$shown / ${p.total}', role: JsText.numeric),
                  ]),
                  const SizedBox(height: 12),
                  InkProgress(value: p.total == 0 ? 0 : shown / p.total, color: ink, height: 6),
                  const SizedBox(height: 10),
                  JsLabel(
                    pendingIds.isNotEmpty
                        ? context.tr('${p.collected} official · ${pendingIds.length} pending · ${p.total - shown} to discover',
                            '${p.collected} رسمي · ${pendingIds.length} بانتظار التحقق · ${p.total - shown} للاكتشاف')
                        : p.isComplete
                            ? context.tr('Region complete. Every stamp here is yours.', 'اكتملت المنطقة. كل أختامها لك.')
                            : context.tr('${p.total - p.collected} more to complete this region.',
                                'تبقّى ${p.total - p.collected} لتكتمل هذه المنطقة.'),
                    role: JsText.bodyS,
                    color: c.textSecondary,
                  ),
                ]),
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 14,
                runSpacing: 16,
                children: [
                  for (final s in stamps)
                    PassportStampView(
                      stamp: s,
                      collected: store.collectedFor(s.id),
                      mission: store.missionStatus(s.id),
                      onTap: () => _push(context, StampDetailScreen(stampId: s.id)),
                    ),
                ],
              ),
              if (pendingIds.isNotEmpty) ...[
                const SizedBox(height: 18),
                InkWell(
                  onTap: () => _push(context, const SyncStatusScreen()),
                  child: _card(
                    context,
                    JsLabel(
                      context.tr('Pending stamps become official once your visit is verified online. Sync status → Profile › Offline & sync.',
                          'تصبح الأختام المؤقتة رسمية بعد التحقق من زيارتك عبر الإنترنت. حالة المزامنة ← حسابي › دون اتصال والمزامنة.'),
                      role: JsText.bodyS,
                    ),
                    color: c.oliveTint,
                  ),
                ),
              ],
              if (hasPoints) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => _push(context, DiscoveryMapScreen(regionId: regionId)),
                  icon: const Icon(Icons.place_outlined),
                  label: Text(context.tr('Discovery points', 'نقاط الاستكشاف')),
                ),
              ],
              if (next != null) ...[
                const SizedBox(height: 20),
                _card(
                  context,
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    JsLabel(context.tr('Collecting ${next.nameEn}', 'كيف تجمع ختم ${next.nameAr}'), role: JsText.title),
                    const SizedBox(height: 6),
                    JsLabel(eligibility(context, next), role: JsText.bodyM, color: c.textSecondary),
                  ]),
                  color: c.oliveTint,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _push(context, CheckInScreen(stampId: next.id)),
                  icon: const Icon(Icons.near_me_outlined),
                  label: Text(context.tr('Check in at ${next.nameEn}', 'سجّل وصولك في ${next.nameAr}')),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// "What counts as a visit" for a stamp.
String eligibility(BuildContext context, PassportStamp s) => MissionCatalog.pointForStamp(s.id) == null
    ? context.tr(
        'Being on site at ${s.nameEn}, confirmed with your location or a staff code. Opening this page or saving the place does not add the stamp.',
        'أن تكون في موقع ${s.nameAr}، ونتأكد من ذلك بموقعك أو برمز من الموظف. فتح هذه الصفحة أو حفظ المكان لا يضيف الختم.',
      )
    : context.tr(
        'Being on site at ${s.nameEn}: take a photo there with the app’s camera, within 150 m. Photos from your gallery don’t count. Opening this page or saving the place does not add the stamp.',
        'أن تكون في موقع ${s.nameAr}: التقط صورة هناك بكاميرا التطبيق، ضمن 150 م. الصور من المعرض لا تُحتسب. فتح هذه الصفحة أو حفظ المكان لا يضيف الختم.',
      );

// ─────────────────────────────────────────────────────────────── Stamp detail
/// Stamp detail: collected (Figma P3) or how to collect (Figma P4).
class StampDetailScreen extends StatelessWidget {
  const StampDetailScreen({super.key, required this.stampId, this.editMemory = false});
  final String stampId;

  /// Opens the memory editor straight away (from the "stamp collected" screen).
  final bool editMemory;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = PassportStore.instance;
    final stamp = PassportCatalog.stamp(stampId)!;
    final region = PassportCatalog.region(stamp.regionId);
    if (editMemory) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) _editMemory(context, stampId);
      });
    }
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: stamp.name(context)),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final got = store.collectedFor(stampId);
          final place = stamp.placeId == null ? null : placeById(stamp.placeId!);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: BoxDecoration(color: c.ablaqLight, borderRadius: BorderRadius.circular(20)),
                child: Center(
                  child: Transform.scale(
                    scale: 1.45,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 30),
                      child: PassportStampView(stamp: stamp, collected: got, mission: store.missionStatus(stampId)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (MissionVisitStore.instance.visitForStamp(stampId) case final visit?) ...[
                InkWell(
                  onTap: () => _push(context, MissionVisitScreen(visitId: visit.visitId)),
                  child: _card(
                    context,
                    Row(children: [
                      Icon(
                        visit.verification == VerificationState.official
                            ? Icons.verified_outlined
                            : visit.verification == VerificationState.rejected
                                ? Icons.gpp_maybe_outlined
                                : Icons.schedule,
                        color: c.textBrand,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: JsLabel(
                          switch (visit.verification) {
                            VerificationState.official => context.tr('Photo mission verified — view your private photo', 'تم التحقق من مهمة التصوير — اعرض صورتك الخاصة'),
                            VerificationState.rejected => context.tr('Photo mission not verified — see why', 'لم يُتحقَّق من مهمة التصوير — اعرف السبب'),
                            _ => context.tr('Photo mission pending verification — view details', 'مهمة التصوير بانتظار التحقق — اعرض التفاصيل'),
                          },
                          role: JsText.bodyM,
                        ),
                      ),
                      JsForwardIcon(color: c.textSecondary),
                    ]),
                    color: c.oliveTint,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (got != null) ...[
                _card(
                  context,
                  padding: EdgeInsets.zero,
                  Column(children: [
                    _fact(context, Icons.calendar_today_outlined, context.tr('Collected', 'تاريخ الجمع'),
                        jsDate(context, got.collectedAt, time: true)),
                    _fact(context, Icons.place_outlined, context.tr('Region', 'المنطقة'), region.name(context)),
                    _fact(context, Icons.verified_user_outlined, context.tr('Verified by', 'طريقة التحقق'), methodLabel(context, got.method)),
                  ]),
                ),
                const SizedBox(height: 20),
                JsSectionHeader(
                  title: context.tr('Your memory', 'ذكراك'),
                  action: got.memory == null ? context.tr('Add', 'إضافة') : context.tr('Edit', 'تعديل'),
                  onAction: () => _editMemory(context, stampId),
                ),
                const SizedBox(height: 8),
                _card(
                  context,
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    JsLabel(
                      got.memory ?? context.tr('A line or two about this visit — only you will see it.', 'سطر أو اثنان عن هذه الزيارة — لن يراها غيرك.'),
                      role: got.memory == null ? JsText.bodyM : JsText.bodyL,
                      color: got.memory == null ? c.textTertiary : c.textPrimary,
                    ),
                    if (got.memory != null) ...[
                      const SizedBox(height: 6),
                      JsLabel(context.tr('Only you can see this note.', 'هذه الملاحظة مرئية لك وحدك.'), role: JsText.bodyS, color: c.textTertiary),
                    ],
                  ]),
                ),
              ] else ...[
                JsLabel(context.tr('What counts as a visit', 'ما الذي يُحتسب زيارة'), role: JsText.h3),
                const SizedBox(height: 6),
                JsLabel(eligibility(context, stamp), role: JsText.bodyM, color: c.textSecondary),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () => _push(context, CheckInScreen(stampId: stampId)),
                  icon: const Icon(Icons.near_me_outlined),
                  label: Text(context.tr('Check in', 'سجّل وصولك')),
                ),
              ],
              if (place != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _push(context, PlaceDetailsScreen(place: place)),
                  icon: const Icon(Icons.info_outline),
                  label: Text(context.tr('About this place', 'عن هذا المكان')),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _fact(BuildContext context, IconData icon, String k, String v) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(children: [
        Icon(icon, size: 20, color: c.textBrand),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(k, role: JsText.labelM, color: c.textTertiary),
            JsLabel(v, role: JsText.bodyM),
          ]),
        ),
      ]),
    );
  }
}

/// Memory editor in a bottom sheet. Back with unsaved text asks first.
Future<void> _editMemory(BuildContext context, String stampId) async {
  final store = PassportStore.instance;
  final initial = store.collectedFor(stampId)?.memory ?? '';
  final saved = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _MemorySheet(initial: initial),
  );
  if (saved == null) return;
  try {
    await store.saveMemory(stampId, saved);
  } on BackendFailure catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(backendMessage(context, e))));
  }
}

class _MemorySheet extends StatefulWidget {
  const _MemorySheet({required this.initial});
  final String initial;

  @override
  State<_MemorySheet> createState() => _MemorySheetState();
}

class _MemorySheetState extends State<_MemorySheet> {
  late final TextEditingController _text = TextEditingController(text: widget.initial);

  bool get _dirty => _text.text != widget.initial;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<bool> _confirmDiscard() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ctx.tr('Discard changes?', 'تجاهل التغييرات؟')),
        content: Text(ctx.tr('Your note hasn’t been saved.', 'لم تُحفظ ملاحظتك.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Keep editing', 'متابعة التعديل'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Discard', 'تجاهل'))),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _text,
      builder: (context, _) => PopScope(
        canPop: !_dirty,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final navigator = Navigator.of(context);
          if (await _confirmDiscard() && mounted) navigator.pop();
        },
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            JsLabel(context.tr('Your memory', 'ذكراك'), role: JsText.h3),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              autofocus: true,
              maxLines: 4,
              maxLength: 280,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: context.tr('What do you want to remember?', 'ما الذي تريد أن تتذكره؟')),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, _text.text),
              child: Text(context.tr('Save memory', 'حفظ الذكرى')),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Why a check-in was refused, in words. Codes come from `verify_check_in`
/// and [CheckInReason].
String _rejectionText(BuildContext context, String code) => switch (code) {
      'not_signed_in' => context.tr('Sign in to check in.', 'سجّل الدخول لتسجيل وصولك.'),
      'too_many_attempts' => context.tr('Too many attempts. Try again in an hour.', 'محاولات كثيرة. حاول مجددًا بعد ساعة.'),
      'too_far' => context.tr('You are too far from this place. No stamp was added.', 'أنت بعيد عن هذا المكان. لم يُضَف أي ختم.'),
      'location_too_inaccurate' => context.tr('Your location is not precise enough. Move to an open area and try again.', 'موقعك غير دقيق بما يكفي. انتقل إلى مكان مفتوح وحاول مجددًا.'),
      'location_not_available' => context.tr('Location check-in is not set up for this place yet.', 'تسجيل الوصول بالموقع غير مُعدّ لهذا المكان بعد.'),
      'invalid_code' => context.tr('This code is not valid for this place.', 'هذا الرمز غير صالح لهذا المكان.'),
      CheckInReason.offline => context.tr('Can’t reach JordanSide. Check your connection and try again.', 'تعذّر الوصول إلى JordanSide. تحقق من الاتصال وحاول مجددًا.'),
      CheckInReason.noLocationAccess => context.tr('Allow location access to check in this way.', 'اسمح بالوصول إلى الموقع لتسجيل وصولك بهذه الطريقة.'),
      CheckInReason.noFix => context.tr('Your location could not be read. Try again.', 'تعذّرت قراءة موقعك. حاول مجددًا.'),
      CheckInReason.mockedLocation => context.tr('A simulated location can’t be used to check in.', 'لا يمكن استخدام موقع وهمي لتسجيل الوصول.'),
      _ => context.tr('This visit could not be verified. No stamp was added.', 'تعذّر التحقق من هذه الزيارة. لم يُضَف أي ختم.'),
    };

// ─────────────────────────────────────────────────────────────── Check-in
/// Ways to verify a visit (Figma P4 methods + P5 location explainer).
class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key, required this.stampId});
  final String stampId;

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  bool _busy = false;

  Future<void> _run(CheckInMethod method, {String? code}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await PassportStore.instance.checkIn(widget.stampId, method, code: code);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case CheckInCollected():
        navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => StampCollectedScreen(stampId: widget.stampId)));
      case CheckInAlreadyCollected():
        messenger.showSnackBar(SnackBar(content: Text(context.tr('This stamp is already in your passport.', 'هذا الختم موجود في جوازك.'))));
      case CheckInRejected(:final reason):
        messenger.showSnackBar(SnackBar(content: Text(_rejectionText(context, reason))));
      case CheckInUnavailable():
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            title: Text(PassportStore.instance.canVerify
                ? ctx.tr('Check-in didn’t work', 'لم ينجح تسجيل الوصول')
                : ctx.tr('Sign in to check in', 'سجّل الدخول لتسجيل وصولك')),
            content: Text(PassportStore.instance.canVerify
                ? ctx.tr('Something went wrong on our side. No stamp was added. Please try again later.',
                    'حدث خطأ من جهتنا. لم يُضَف أي ختم. حاول لاحقًا.')
                : ctx.tr('Stamps are saved to your account, and each visit is verified first. No stamp was added.',
                    'تُحفظ الأختام في حسابك، ونتحقق من كل زيارة أولًا. لم يُضَف أي ختم.')),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('OK', 'حسناً')))],
          ),
        );
    }
  }

  Future<void> _staffCode() async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ctx.tr('Enter a staff code', 'أدخل رمز الموظف')),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(hintText: ctx.tr('Code from the site staff', 'الرمز من موظفي الموقع')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('Cancel', 'إلغاء'))),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: Text(ctx.tr('Check in', 'تسجيل'))),
        ],
      ),
    );
    controller.dispose();
    if (code != null && code.isNotEmpty) await _run(CheckInMethod.staffCode, code: code);
  }

  /// Camera only: the capture screen has no gallery and checks the location
  /// when the photo is taken. The server decides about the stamp.
  Future<void> _photo(DiscoveryPoint? point) async {
    if (point == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.tr('Photo check-in is not set up for this place yet.', 'التسجيل بالصورة غير مُعدّ لهذا المكان بعد.')),
      ));
      return;
    }
    // Demo: simulated on the device. Guests: asked to sign in.
    if (DemoMode.isActive || !PassportStore.instance.canVerify) return _run(CheckInMethod.photoMission);
    pushMission(context, MissionCameraScreen(pointId: point.id));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final stamp = PassportCatalog.stamp(widget.stampId)!;
    final point = MissionCatalog.pointForStamp(widget.stampId);
    Widget method(IconData icon, String title, String body, VoidCallback onTap, {String? tag}) => InkWell(
          onTap: _busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 20, color: c.textBrand),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: JsLabel(title, role: JsText.title)),
                    if (tag != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: c.accent.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(999)),
                        child: JsLabel(tag, role: JsText.labelM, color: c.textAccent),
                      ),
                    ],
                  ]),
                  JsLabel(body, role: JsText.bodyS, color: c.textSecondary),
                ]),
              ),
              JsForwardIcon(color: c.textTertiary),
            ]),
          ),
        );
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Check in', 'سجّل وصولك')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          JsLabel(stamp.name(context), role: JsText.h2),
          const SizedBox(height: 6),
          JsLabel(eligibility(context, stamp), role: JsText.bodyM, color: c.textSecondary),
          if (DemoMode.isActive) ...[
            const SizedBox(height: 12),
            _card(context, JsLabel(context.tr('Demo mode: check-ins are simulated on this device and are not verified.', 'الوضع التجريبي: تسجيل الوصول محاكاة على هذا الجهاز وغير مؤكَّد.'), role: JsText.bodyS), color: c.warningBg),
          ],
          const SizedBox(height: 18),
          _card(
            context,
            padding: EdgeInsets.zero,
            Column(children: [
              method(Icons.photo_camera_outlined, context.tr('Take a photo here', 'التقط صورة هنا'),
                  context.tr('With the camera, at the place. No gallery uploads.', 'بالكاميرا وأنت في المكان. بدون رفع من المعرض.'), () => _photo(point),
                  tag: point == null ? context.tr('Not available yet', 'غير متاح بعد') : null),
              Divider(height: 1, color: c.border),
              method(Icons.near_me_outlined, context.tr('Check in with location', 'سجّل الوصول بموقعك'),
                  context.tr('Once, within 300 m. Never in the background.', 'مرة واحدة ضمن 300 م. ولا يعمل في الخلفية أبداً.'),
                  () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => LocationCheckInScreen(stampId: widget.stampId, onContinue: () => _run(CheckInMethod.location)),
                      ))),
              Divider(height: 1, color: c.border),
              method(Icons.pin_outlined, context.tr('Enter a staff code', 'أدخل رمز الموظف'),
                  context.tr('If GPS is unreliable, ask the site staff.', 'إن لم يكن تحديد الموقع دقيقاً، اسأل موظفي الموقع.'), _staffCode),
            ]),
          ),
          if (_busy) ...[const SizedBox(height: 20), const Center(child: CircularProgressIndicator())],
        ],
      ),
    );
  }
}

/// Explains location use before any permission prompt (Figma P5).
class LocationCheckInScreen extends StatelessWidget {
  const LocationCheckInScreen({super.key, required this.stampId, required this.onContinue});
  final String stampId;
  final Future<void> Function() onContinue;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final stamp = PassportCatalog.stamp(stampId)!;
    final points = [
      context.tr('Used only for this check-in', 'يُستخدم لهذا التسجيل فقط'),
      context.tr('You can still browse and plan without it', 'يمكنك التصفح والتخطيط دونه'),
      context.tr('Prefer not to? Ask the site staff for a code instead', 'لا تفضّل ذلك؟ اطلب رمزًا من موظفي الموقع بدلاً منه'),
    ];
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Check in', 'سجّل وصولك')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Center(
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(shape: BoxShape.circle, color: c.oliveTint, border: Border.all(color: c.accent, width: 1.5)),
              child: Icon(Icons.place_outlined, size: 44, color: c.textBrand),
            ),
          ),
          const SizedBox(height: 18),
          JsLabel(context.tr('Confirm you are at ${stamp.nameEn}', 'أكّد أنك في ${stamp.nameAr}'), role: JsText.h2, align: TextAlign.center),
          const SizedBox(height: 8),
          JsLabel(
            context.tr(
              'JordanSide checks your location once, right now, to confirm you are within 300 m. It is not stored as a track and never runs in the background.',
              'يتحقق JordanSide من موقعك مرة واحدة الآن ليتأكد أنك ضمن 300 م. لا يُحفظ كمسار ولا يعمل في الخلفية أبداً.',
            ),
            role: JsText.bodyM,
            color: c.textSecondary,
            align: TextAlign.center,
          ),
          const SizedBox(height: 18),
          _card(
            context,
            Column(children: [
              for (final p in points)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(children: [
                    Icon(Icons.check, size: 18, color: c.success),
                    const SizedBox(width: 10),
                    Expanded(child: JsLabel(p, role: JsText.bodyM)),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await onContinue();
            },
            child: Text(context.tr('Continue', 'متابعة')),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(context.tr('Not now', 'ليس الآن')),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── Reward
/// Short, calm "stamp collected" moment (Figma P6). The press animation
/// plays once (600 ms) and is skipped with reduced motion.
class StampCollectedScreen extends StatefulWidget {
  const StampCollectedScreen({super.key, required this.stampId});
  final String stampId;

  @override
  State<StampCollectedScreen> createState() => _StampCollectedScreenState();
}

class _StampCollectedScreenState extends State<StampCollectedScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _press.value = 1;
    } else if (!_press.isAnimating && _press.value == 0) {
      _press.forward();
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = PassportStore.instance;
    final stamp = PassportCatalog.stamp(widget.stampId)!;
    final region = PassportCatalog.region(stamp.regionId);
    final p = store.progress(region.id);
    return Scaffold(
      backgroundColor: JsColors.basalt,
      // Fills the screen when there is room, scrolls on short phones and with
      // large text.
      body: SafeArea(
        child: CustomScrollView(slivers: [SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(children: [
            Align(alignment: AlignmentDirectional.centerStart, child: JsBackButton(onDark: true)),
            const Spacer(),
            const PassportSeal(size: 84),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: JsLabel(context.tr('STAMP COLLECTED', 'تمّ جمع الختم'), role: JsText.caps, color: JsColors.brass),
            ),
            const SizedBox(height: 24),
            AnimatedBuilder(
              animation: _press,
              builder: (context, child) {
                final t = Curves.easeOutBack.transform(_press.value);
                return Opacity(
                  opacity: _press.value.clamp(0.0, 1.0),
                  child: Transform.scale(scale: 1.6 - 0.3 * t, child: child),
                );
              },
              child: Theme(
                data: Theme.of(context),
                child: PassportStampView(stamp: stamp, collected: store.collectedFor(stamp.id)),
              ),
            ),
            const SizedBox(height: 40),
            JsLabel('${stamp.name(context)} · ${region.name(context)}', role: JsText.h2, color: JsColors.limestone, align: TextAlign.center),
            const SizedBox(height: 8),
            JsLabel(
              p.isComplete
                  ? context.tr('${p.collected} of ${p.total} ${region.nameEn} stamps — region complete.', '${p.collected} من ${p.total} أختام ${region.nameAr} — اكتملت المنطقة.')
                  : context.tr('${p.collected} of ${p.total} ${region.nameEn} stamps.', '${p.collected} من ${p.total} أختام ${region.nameAr}.'),
              role: JsText.bodyM,
              color: const Color(0xFFC9C6BD),
              align: TextAlign.center,
            ),
            // Shown only after the visit was checked and counted (demo).
            ListenableBuilder(
              listenable: RewardsStore.instance,
              builder: (context, _) => switch (RewardsStore.instance.entryFor('stamp:${stamp.id}')) {
                final e? => Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: JsLabel(context.tr('${e.points} points added', 'انضاف إلك ${pointsText(context, e.points)}'), role: JsText.labelL, color: JsColors.brass),
                  ),
                null => const SizedBox.shrink(),
              },
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
                  builder: (_) => StampDetailScreen(stampId: stamp.id, editMemory: true),
                )),
                icon: const Icon(Icons.edit_outlined),
                label: Text(context.tr('Add a memory', 'أضف ذكرى')),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: JsColors.limestone, side: const BorderSide(color: Colors.white38)),
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(context.tr('Done', 'تم')),
              ),
            ),
          ]),
          ),
        )]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── Achievements
/// Optional rewards (Figma P8). No deadlines, no leaderboards.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = PassportStore.instance;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Achievements', 'الإنجازات')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            JsLabel(
              context.tr('Extra seals for the way you explore. They never block a destination stamp, and there are no deadlines or leaderboards.',
                  'أختام إضافية لطريقتك في الاستكشاف. لا تمنع أي ختم وجهة، ولا مواعيد نهائية ولا لوحات منافسة.'),
              role: JsText.bodyM,
              color: c.textSecondary,
            ),
            const SizedBox(height: 16),
            LayoutBuilder(builder: (context, box) {
              final w = (box.maxWidth - 12) / 2;
              return Wrap(spacing: 12, runSpacing: 12, children: [
                for (final a in store.achievements)
                  SizedBox(
                    width: w,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => showAchievementDetail(context, a),
                      child: _card(
                      context,
                      Column(children: [
                        AchievementSeal(progress: a, size: 80),
                        const SizedBox(height: 10),
                        JsLabel(a.achievement.name(context), role: JsText.title, align: TextAlign.center),
                        const SizedBox(height: 2),
                        JsLabel(
                          a.earned ? context.tr('Earned', 'نِلته') : '${a.value.clamp(0, a.achievement.threshold)} / ${a.achievement.threshold}',
                          role: JsText.bodyS,
                          color: c.textTertiary,
                        ),
                      ]),
                    ),
                    ),
                  ),
              ]);
            }),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── History
/// Verified visits, newest first (Figma P9).
class VisitHistoryScreen extends StatelessWidget {
  const VisitHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = PassportStore.instance;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Visit history', 'سجل الزيارات')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final all = store.collected;
          if (all.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: JsLabel(context.tr('Verified visits will appear here.', 'ستظهر زياراتك المؤكَّدة هنا.'),
                    role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              for (final s in all)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: c.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: c.border)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _push(context, StampDetailScreen(stampId: s.stampId)),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(children: [
                          Transform.scale(
                            scale: 0.62,
                            child: PassportStampView(stamp: PassportCatalog.stamp(s.stampId)!, collected: s, small: true, tilt: false),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              JsLabel(PassportCatalog.stamp(s.stampId)!.name(context), role: JsText.title),
                              JsLabel(
                                '${PassportCatalog.region(PassportCatalog.stamp(s.stampId)!.regionId).name(context)} · ${stampDate(context, s.collectedAt)} · ${methodLabel(context, s.method)}',
                                role: JsText.bodyS,
                                color: c.textSecondary,
                              ),
                            ]),
                          ),
                          JsForwardIcon(color: c.textTertiary),
                        ]),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
