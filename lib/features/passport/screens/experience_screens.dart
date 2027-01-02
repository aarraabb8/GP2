import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/day_picker.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../discover/data/demo_discover_catalog.dart';
import '../../discover/models/discover_item.dart';
import '../../rewards/data/rewards_store.dart';
import '../../rewards/screens/rewards_screens.dart' show PointsRewardsScreen;
import '../../rewards/widgets/reward_widgets.dart';
import '../data/experience_store.dart';

// Document an experience (Figma V2 · page 51, R3–R5): choose what you tried,
// when, and add a photo. It joins the passport only after it was checked.

void _push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// Small copy of a photo for this device, so a large original is never kept.
Future<String> _shrink(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: 320);
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  codec.dispose();
  return base64Encode(data!.buffer.asUint8List());
}

/// The traveller's experiences with their check status.
class MyExperiencesScreen extends StatefulWidget {
  const MyExperiencesScreen({super.key});

  @override
  State<MyExperiencesScreen> createState() => _MyExperiencesScreenState();
}

class _MyExperiencesScreenState extends State<MyExperiencesScreen> {
  final _store = ExperienceStore.instance;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: context.tr('Local experiences', 'تجارب محلية')),
        bottomNavigationBar: _store.available
            ? JsCtaBar(children: [
                FilledButton.icon(
                  onPressed: () => _push(context, const DocumentExperienceScreen()),
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: Text(context.tr('Document an experience', 'وثّق تجربتك')),
                ),
              ])
            : null,
        body: JsReadableWidth(
          child: ListenableBuilder(
            listenable: _store,
            builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
              if (_store.records.isEmpty)
                StateNotice(
                  icon: Icons.photo_camera_outlined,
                  title: context.tr('Nothing here yet', 'لسا ما في إشي هون'),
                  text: context.tr('Experiences you document show here.', 'التجارب اللي بتوثقها بتظهر هون.'),
                ),
              for (final r in _store.records)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: JsCard(
                    onTap: () => _push(context, ExperienceStatusScreen(recordId: r.id)),
                    child: Row(children: [
                      ExperiencePhoto(record: r, size: 56),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          JsLabel(context.tr(r.titleEn, r.titleAr), role: JsText.labelL, maxLines: 2),
                          JsLabel('${context.tr(r.placeEn, r.placeAr)} · ${jsShortDate(context, r.date)}', role: JsText.bodyS, color: context.js.textSecondary),
                          const SizedBox(height: 4),
                          _StatusBadge(r.status),
                        ]),
                      ),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.status);
  final ExperienceStatus status;
  @override
  Widget build(BuildContext context) => status == ExperienceStatus.added
      ? JsBadge(context.tr('In your passport', 'بجوازك'), tone: JsTone.success)
      : JsBadge(context.tr('Being checked', 'قيد التحقق'), tone: JsTone.warning);
}

class ExperiencePhoto extends StatelessWidget {
  const ExperiencePhoto({super.key, required this.record, required this.size});
  final ExperienceRecord record;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final photo = record.photo;
    return ClipRRect(
      borderRadius: BorderRadius.circular(JsRadius.lg),
      child: photo == null
          ? Container(width: size, height: size, color: c.oliveTint, child: Icon(Icons.photo_outlined, color: c.textBrand))
          : Image.memory(base64Decode(photo), width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true),
    );
  }
}

class DocumentExperienceScreen extends StatefulWidget {
  const DocumentExperienceScreen({super.key, this.pickPhoto});

  /// Photo picker, replaceable in tests.
  final Future<Uint8List?> Function()? pickPhoto;

  @override
  State<DocumentExperienceScreen> createState() => _DocumentExperienceScreenState();
}

class _DocumentExperienceScreenState extends State<DocumentExperienceScreen> {
  static const _maxBytes = 10 * 1024 * 1024;

  DiscoverItem? _item;
  late DateTime _date = DateUtils.dateOnly(DemoClock.now());
  Uint8List? _photo;
  final _note = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<Uint8List?> _pick() async {
    if (widget.pickPhoto != null) return widget.pickPhoto!();
    final result = await FilePicker.pickFiles(type: FileType.image, withData: true);
    return result?.files.firstOrNull?.bytes;
  }

  Future<void> _choosePhoto() async {
    final unreadable = context.tr('This photo could not be opened. Try another one.', 'ما قدرنا نفتح الصورة. جرّب صورة ثانية.');
    final tooBig = context.tr('This photo is larger than 10 MB.', 'الصورة أكبر من 10 ميغابايت.');
    try {
      final bytes = await _pick();
      if (bytes == null || !mounted) return;
      setState(() {
        _error = bytes.length > _maxBytes ? tooBig : null;
        if (bytes.length <= _maxBytes) _photo = bytes;
      });
    } on Object {
      if (mounted) setState(() => _error = unreadable);
    }
  }

  Future<void> _chooseItem() async {
    final item = await showModalBottomSheet<DiscoverItem>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => const _ItemPicker(),
    );
    if (item != null) setState(() => _item = item);
  }

  Future<void> _chooseDate() async {
    final now = DemoClock.now();
    final d = await pickDay(context: context, initialDate: _date, firstDate: now.subtract(const Duration(days: 365)), lastDate: now);
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    final item = _item, photo = _photo;
    if (item == null || photo == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final unreadable = context.tr('This photo could not be opened. Try another one.', 'ما قدرنا نفتح الصورة. جرّب صورة ثانية.');
    String small;
    try {
      small = await _shrink(photo);
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = unreadable;
        });
      }
      return;
    }
    final (issue, record) = await ExperienceStore.instance.submit(
      itemId: item.id,
      titleEn: item.name,
      titleAr: item.nameAr,
      placeEn: item.areaEn,
      placeAr: item.areaAr,
      date: _date,
      photoBytes: photo,
      photo: small,
      note: _note.text,
    );
    if (!mounted) return;
    if (record != null) {
      await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => ExperienceStatusScreen(recordId: record.id)));
      return;
    }
    setState(() {
      _busy = false;
      _error = switch (issue) {
        ExperienceIssue.samePhoto => context.tr('You already used this photo for another experience.', 'استخدمت هالصورة قبل لتجربة ثانية.'),
        ExperienceIssue.sameDay => context.tr('You already saved this experience on this day.', 'سجّلت هالتجربة قبل بنفس اليوم.'),
        ExperienceIssue.future => context.tr('Choose a day that has passed.', 'اختر يوم مرّ.'),
        _ => context.tr('This is not available now.', 'هالإشي مش متاح هلأ.'),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final item = _item, photo = _photo;
    if (!ExperienceStore.instance.available) {
      return Scaffold(
        backgroundColor: c.canvas,
        appBar: JsTopBar(title: context.tr('Document an experience', 'وثّق تجربتك')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: JsNotice(title: context.tr('Not open yet', 'لسا ما فتحت'), text: context.tr('This opens when JordanSide can check photos.', 'بتفتح لما يصير عنا فحص للصور.')),
        ),
      );
    }
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Document an experience', 'وثّق تجربتك')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: item == null || photo == null || _busy ? null : _save,
          child: Text(_busy ? context.tr('Saving…', 'عم نحفظ…') : context.tr('Save to my passport', 'احفظها بجوازي')),
        ),
      ]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          MenuRow(
            icon: Icons.local_activity_outlined,
            title: item == null ? context.tr('What did you try?', 'شو جرّبت؟') : item.nameOf(context),
            subtitle: item == null
                ? context.tr('From the experiences listed in JordanSide', 'من التجارب الموجودة عنا بالتطبيق')
                : context.tr(item.areaEn, item.areaAr),
            onTap: _chooseItem,
          ),
          const SizedBox(height: 10),
          MenuRow(
            icon: Icons.calendar_today_outlined,
            title: context.tr('When?', 'متى؟'),
            subtitle: jsDate(context, _date),
            onTap: _chooseDate,
          ),
          const SizedBox(height: 18),
          JsLabel(context.tr('Your photo', 'صورتك'), role: JsText.title),
          const SizedBox(height: 8),
          if (photo == null)
            JsCard(
              onTap: _choosePhoto,
              color: c.oliveTint,
              child: SizedBox(
                height: 140,
                width: double.infinity,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.add_a_photo_outlined, size: 32, color: c.textBrand),
                  const SizedBox(height: 8),
                  JsLabel(context.tr('Choose a photo', 'اختر صورة'), role: JsText.labelL, color: c.textBrand),
                ]),
              ),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(JsRadius.xl),
              child: Image.memory(
                photo,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                semanticLabel: context.tr('Your photo', 'صورتك'),
                errorBuilder: (_, __, ___) => Container(height: 200, color: c.surfaceAlt, child: Icon(Icons.broken_image_outlined, color: c.textTertiary)),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(onPressed: _choosePhoto, child: Text(context.tr('Change photo', 'غيّر الصورة'))),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _note,
            maxLength: 200,
            maxLines: 3,
            minLines: 1,
            decoration: InputDecoration(labelText: context.tr('A note (optional)', 'ملاحظة (اختياري)')),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            JsNotice(tone: JsTone.danger, icon: Icons.error_outline, title: _error!),
          ],
          const SizedBox(height: 10),
          JsNotice(
            tone: JsTone.brand,
            icon: Icons.lock_outline,
            title: context.tr('Your photo stays private', 'صورتك بتضل خاصة'),
            text: context.tr('In the demo it never leaves this device.', 'بالتجربة ما بتطلع من هالجهاز.'),
          ),
        ]),
      ),
    );
  }
}

class _ItemPicker extends StatefulWidget {
  const _ItemPicker();
  @override
  State<_ItemPicker> createState() => _ItemPickerState();
}

class _ItemPickerState extends State<_ItemPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final i in demoDiscoverItems)
        if (i.isActivity && i.matches(_query)) i,
    ];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.75,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: context.tr('What did you try?', 'شو جرّبت؟')),
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(child: JsLabel(context.tr('No experience matches.', 'ما في تجربة مطابقة.')))
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, i) => ListTile(
                        leading: Icon(items[i].type.icon),
                        title: Text(items[i].nameOf(context)),
                        subtitle: Text(context.tr(items[i].areaEn, items[i].areaAr)),
                        onTap: () => Navigator.pop(context, items[i]),
                      ),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// R4 "Being checked" and R5 "Experience added".
class ExperienceStatusScreen extends StatelessWidget {
  const ExperienceStatusScreen({super.key, required this.recordId});
  final String recordId;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = ExperienceStore.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([store, RewardsStore.instance]),
      builder: (context, _) {
        final r = store.byId(recordId);
        if (r == null) {
          return Scaffold(appBar: JsTopBar(title: context.tr('Local experiences', 'تجارب محلية')), body: const SizedBox.shrink());
        }
        final added = r.status == ExperienceStatus.added;
        final entry = RewardsStore.instance.entryFor('experience:${r.id}');
        final steps = [
          (context.tr('Saved', 'انحفظت'), true),
          (context.tr('We check the photo', 'بنتحقق من الصورة'), added),
          (context.tr('Added to your passport', 'بتنضاف لجوازك'), added),
        ];
        return Scaffold(
          backgroundColor: c.canvas,
          appBar: JsTopBar(title: added ? context.tr('Experience added', 'التجربة انضافت') : context.tr('Being checked', 'قيد التحقق')),
          body: JsReadableWidth(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
              Center(child: ExperiencePhoto(record: r, size: 140)),
              const SizedBox(height: 14),
              JsLabel(context.tr(r.titleEn, r.titleAr), role: JsText.h2, align: TextAlign.center),
              JsLabel('${context.tr(r.placeEn, r.placeAr)} · ${jsDate(context, r.date)}', color: c.textSecondary, align: TextAlign.center),
              if (r.note != null) ...[const SizedBox(height: 8), JsLabel(r.note!, align: TextAlign.center)],
              const SizedBox(height: 18),
              if (added)
                JsNotice(
                  tone: JsTone.success,
                  icon: Icons.verified_outlined,
                  title: entry == null ? context.tr('Experience added', 'التجربة انضافت') : context.tr('${entry.points} points added', 'انضاف إلك ${entry.points} نقطة'),
                  text: context.tr('Your photo was checked.', 'تحققنا من صورتك.'),
                )
              else
                JsCard(
                  child: Column(children: [
                    for (final (label, done) in steps)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, size: 20, color: done ? c.success : c.textTertiary),
                          const SizedBox(width: 10),
                          Expanded(child: JsLabel(label)),
                        ]),
                      ),
                  ]),
                ),
              const SizedBox(height: 18),
              if (added)
                FilledButton(
                  onPressed: () => _push(context, const PointsRewardsScreen()),
                  child: Text(context.tr('Points and rewards', 'النقاط والمكافآت')),
                )
              else
                JsNotice(
                  title: context.tr('Nobody checks photos in the demo', 'بالتجربة ما في حدا بفحص الصور'),
                  text: context.tr('You can play that part yourself.', 'بتقدر تلعب هالدور بنفسك.'),
                  action: context.tr('Demo: finish the check', 'تجربة: خلّص التحقق'),
                  onAction: () => store.demoFinishCheck(r.id),
                ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                child: Text(context.tr('Back to my passport', 'ارجع لجوازي')),
              ),
            ]),
          ),
        );
      },
    );
  }
}
