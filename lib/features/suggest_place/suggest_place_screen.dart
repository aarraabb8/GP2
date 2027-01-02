import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/demo/demo_mode.dart';
import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_components.dart';
import '../bookings/widgets/booking_widgets.dart';
import '../missions/services/location_service.dart';
import 'place_suggestion.dart';

/// Suggest a place (Figma page 21, S0–S10).
class SuggestPlaceScreen extends StatefulWidget {
  const SuggestPlaceScreen({super.key});

  @override
  State<SuggestPlaceScreen> createState() => _SuggestPlaceScreenState();
}

class _SuggestPlaceScreenState extends State<SuggestPlaceScreen> {
  int step = 1;
  final name = TextEditingController();
  final area = TextEditingController();
  final description = TextEditingController();
  final story = TextEditingController();
  final guideName = TextEditingController();
  final guideContact = TextEditingController();
  final email = TextEditingController();
  double? lat, lng;
  bool locating = false;
  String? locationError;
  bool knowsGuide = false;
  final photos = <(String, Uint8List)>[];
  bool sending = false;

  @override
  void initState() {
    super.initState();
    if (!DemoMode.isActive) {
      try {
        email.text = Supabase.instance.client.auth.currentUser?.email ?? '';
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    for (final c in [name, area, description, story, guideName, guideContact, email]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _errorFor(int s) => switch (s) {
        1 => SuggestionValidator.name(name.text) ?? SuggestionValidator.area(area.text),
        2 => SuggestionValidator.description(description.text),
        5 => SuggestionValidator.email(email.text) ?? (knowsGuide ? SuggestionValidator.guideContact(guideContact.text) : null),
        _ => null,
      };

  Future<void> _locate() async {
    setState(() {
      locating = true;
      locationError = null;
    });
    final svc = GeolocatorLocationService.instance;
    try {
      var a = await svc.availability();
      if (a == LocationAvailability.denied) a = await svc.requestPermission();
      final fix = await svc.currentFix();
      setState(() {
        lat = fix.latitude;
        lng = fix.longitude;
      });
    } on LocationUnavailable catch (e) {
      if (!mounted) return;
      setState(() => locationError = switch (e.availability) {
            LocationAvailability.serviceDisabled => context.tr('Location services are off.', 'خدمات الموقع متوقفة.'),
            LocationAvailability.denied || LocationAvailability.deniedForever =>
              context.tr('Location permission was not given. You can still describe the place.', 'لم يُمنح إذن الموقع. يمكنك وصف المكان رغم ذلك.'),
            _ => context.tr('Could not get your location.', 'تعذّر تحديد موقعك.'),
          });
    } on Object {
      if (mounted) setState(() => locationError = context.tr('Could not get your location.', 'تعذّر تحديد موقعك.'));
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> _pickPhotos() async {
    final result = await FilePicker.pickFiles(type: FileType.image, allowMultiple: true, withData: true);
    if (result == null) return;
    setState(() {
      for (final f in result.files) {
        if (photos.length >= 5) break;
        if (f.bytes != null && f.size <= 8 * 1024 * 1024) photos.add((f.name, f.bytes!));
      }
    });
  }

  Future<void> _submit() async {
    setState(() => sending = true);
    final s = PlaceSuggestion(
      id: '',
      placeName: name.text.trim(),
      area: area.text.trim(),
      description: description.text.trim(),
      story: story.text.trim(),
      email: email.text.trim(),
      latitude: lat,
      longitude: lng,
      guideName: knowsGuide && guideName.text.trim().isNotEmpty ? guideName.text.trim() : null,
      guideContact: knowsGuide && guideContact.text.trim().isNotEmpty ? guideContact.text.trim() : null,
      status: SuggestionStatus.submitted,
      createdAt: DateTime.now(),
    );
    final saved = await PlaceSuggestionRepository.instance.submit(s, photos);
    if (!mounted) return;
    setState(() => sending = false);
    Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => SuggestionSentScreen(suggestion: saved)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final titles = [
      context.tr('Place & location', 'المكان والموقع'),
      context.tr('Description', 'الوصف'),
      context.tr('History & cultural story', 'التاريخ والحكاية الثقافية'),
      context.tr('Photos (optional)', 'الصور (اختياري)'),
      context.tr('Guide & contact', 'المرشد والتواصل'),
    ];
    final err = _errorFor(step);
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(
        title: context.tr('Suggest a place', 'اقترح مكانًا'),
        trailing: IconButton(
          tooltip: context.tr('My suggestions', 'اقتراحاتي'),
          icon: Icon(Icons.history, color: c.textPrimary),
          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const MySuggestionsScreen())),
        ),
        onBack: () => step == 1 ? Navigator.pop(context) : setState(() => step--),
      ),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: err != null || sending ? null : (step < 5 ? () => setState(() => step++) : _submit),
          child: sending
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(step < 5 ? context.tr('Continue', 'متابعة') : context.tr('Submit suggestion', 'إرسال الاقتراح')),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
        StepHeader(step: step, count: 5, title: titles[step - 1]),
        const SizedBox(height: 16),
        ...switch (step) {
          1 => [
              Text(context.tr('Know a place JordanSide doesn\'t cover yet? Tell us about it.',
                  'تعرف مكانًا لا تغطيه JordanSide بعد؟ أخبرنا عنه.'),
                  style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
              const SizedBox(height: 12),
              TextField(controller: name, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.tr('Place name', 'اسم المكان'))),
              const SizedBox(height: 12),
              TextField(controller: area, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.tr('Town, area or nearest landmark', 'البلدة أو المنطقة أو أقرب معلم'))),
              const SizedBox(height: 12),
              SectionCard(title: context.tr('Location on the map', 'الموقع على الخريطة'), children: [
                Text(
                  lat == null
                      ? context.tr('Optional. Use your current location if you are at the place now.', 'اختياري. استخدم موقعك الحالي إن كنت في المكان الآن.')
                      : '${lat!.toStringAsFixed(5)}, ${lng!.toStringAsFixed(5)}',
                  style: JsType.of(context, JsText.bodyM, color: c.textSecondary),
                ),
                if (locationError != null) Text(locationError!, style: JsType.of(context, JsText.bodyS, color: c.danger)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: locating ? null : _locate,
                  icon: locating
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.my_location),
                  label: Text(context.tr('Use my current location', 'استخدم موقعي الحالي')),
                ),
                Text(context.tr('You can’t choose a point on the map here yet. The nearest landmark above is enough.', 'لسا ما بتقدر تختار نقطة على الخريطة من هون. أقرب معلم فوق بيكفي.'),
                    style: JsType.of(context, JsText.bodyS, color: c.textTertiary)),
              ]),
            ],
          2 => [
              TextField(
                controller: description,
                maxLines: 6,
                maxLength: 1500,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: context.tr('What is it and why visit?', 'ما هو ولماذا يُزار؟'),
                  helperText: context.tr('At least 20 characters', '20 حرفًا على الأقل'),
                ),
              ),
            ],
          3 => [
              Text(context.tr('Share what you know about its history and the stories locals tell. Our team checks facts before anything is published.',
                  'شارك ما تعرفه عن تاريخه والحكايات التي يرويها أهله. يتحقق فريقنا من المعلومات قبل أي نشر.'),
                  style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
              const SizedBox(height: 12),
              TextField(controller: story, maxLines: 8, maxLength: 3000, decoration: InputDecoration(labelText: context.tr('History & story (optional)', 'التاريخ والحكاية (اختياري)'))),
            ],
          4 => [
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (var i = 0; i < photos.length; i++)
                  Stack(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(JsRadius.lg),
                      child: Image.memory(photos[i].$2, width: 96, height: 96, fit: BoxFit.cover),
                    ),
                    PositionedDirectional(
                      top: 2,
                      end: 2,
                      child: IconButton.filledTonal(
                        tooltip: context.tr('Remove', 'إزالة'),
                        iconSize: 16,
                        onPressed: () => setState(() => photos.removeAt(i)),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ]),
                if (photos.length < 5)
                  InkWell(
                    onTap: _pickPhotos,
                    borderRadius: BorderRadius.circular(JsRadius.lg),
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        border: Border.all(color: c.borderStrong),
                        borderRadius: BorderRadius.circular(JsRadius.lg),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.add_photo_alternate_outlined, color: c.textBrand),
                        Text(context.tr('Add', 'إضافة'), style: JsType.of(context, JsText.labelM)),
                      ]),
                    ),
                  ),
              ]),
              const SizedBox(height: 8),
              Text(context.tr('Up to 5 photos, 8 MB each. Only you and the review team can see them.',
                  'حتى 5 صور، 8 ميغابايت لكل صورة. تراها أنت وفريق المراجعة فقط.'),
                  style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
            ],
          _ => [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('I know a guide for this place', 'أعرف مرشدًا لهذا المكان')),
                value: knowsGuide,
                onChanged: (v) => setState(() => knowsGuide = v),
              ),
              if (knowsGuide) ...[
                TextField(controller: guideName, decoration: InputDecoration(labelText: context.tr('Guide name (optional)', 'اسم المرشد (اختياري)'))),
                const SizedBox(height: 12),
                TextField(
                  controller: guideContact,
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: context.tr('Guide phone or email (if available)', 'هاتف المرشد أو بريده (إن وُجد)')),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                // Emails are left-to-right even in Arabic layouts.
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.email],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: context.tr('Your email for follow-up', 'بريدك الإلكتروني للمتابعة'),
                  errorText: email.text.isNotEmpty && SuggestionValidator.email(email.text) != null
                      ? context.tr('Enter a valid email', 'أدخل بريدًا صحيحًا')
                      : null,
                ),
              ),
            ],
        },
      ]),
    );
  }
}

Widget suggestionPill(BuildContext context, SuggestionStatus s) => switch (s) {
      SuggestionStatus.draft => StatusPill(context.tr('Saved on this device', 'محفوظ على الجهاز'), tone: PillTone.warning),
      SuggestionStatus.submitted => StatusPill(context.tr('Submitted', 'مُرسَل'), tone: PillTone.brand),
      SuggestionStatus.underReview => StatusPill(context.tr('Under review', 'قيد المراجعة'), tone: PillTone.warning),
      SuggestionStatus.infoNeeded => StatusPill(context.tr('Info needed', 'مطلوب معلومات'), tone: PillTone.warning),
      SuggestionStatus.approved => StatusPill(context.tr('Approved', 'مقبول'), tone: PillTone.success),
      SuggestionStatus.rejected => StatusPill(context.tr('Not accepted', 'غير مقبول'), tone: PillTone.danger),
    };

class SuggestionSentScreen extends StatelessWidget {
  const SuggestionSentScreen({super.key, required this.suggestion});
  final PlaceSuggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final draft = suggestion.status == SuggestionStatus.draft;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Suggest a place', 'اقترح مكانًا')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => const MySuggestionsScreen())),
          child: Text(context.tr('My suggestions', 'اقتراحاتي')),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        StateMessage(
          icon: draft ? Icons.save_outlined : Icons.mark_email_read_outlined,
          title: draft ? context.tr('Saved on this device', 'حُفظ على هذا الجهاز') : context.tr('Thank you! Suggestion submitted', 'شكرًا! تم إرسال الاقتراح'),
          body: draft
              ? context.tr('The suggestions service is not connected yet (or you are offline / not signed in), so our team has not received it.',
                  'خدمة الاقتراحات غير مربوطة بعد (أو أنت غير متصل / غير مسجّل)، لذا لم يستلمه فريقنا.')
              : context.tr('We will review it and email ${suggestion.email} if we need more details.',
                  'سنراجعه ونراسل ${suggestion.email} إن احتجنا تفاصيل أكثر.'),
        ),
        Center(child: suggestionPill(context, suggestion.status)),
      ]),
    );
  }
}

class MySuggestionsScreen extends StatefulWidget {
  const MySuggestionsScreen({super.key});

  @override
  State<MySuggestionsScreen> createState() => _MySuggestionsScreenState();
}

class _MySuggestionsScreenState extends State<MySuggestionsScreen> {
  final repo = PlaceSuggestionRepository.instance;

  @override
  void initState() {
    super.initState();
    repo.load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('My suggestions', 'اقتراحاتي')),
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          if (repo.items.isEmpty) {
            return StateMessage(icon: Icons.add_location_alt_outlined, title: context.tr('No suggestions yet', 'لا اقتراحات بعد'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: repo.items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final s = repo.items[i];
              return SectionCard(children: [
                Row(children: [
                  Expanded(child: Text(s.placeName, style: JsType.of(context, JsText.title))),
                  suggestionPill(context, s.status),
                ]),
                Text(s.area, style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
                if (s.reviewNote != null) ...[
                  const SizedBox(height: 6),
                  Text(s.reviewNote!, style: JsType.of(context, JsText.bodyM)),
                ],
              ]);
            },
          );
        },
      ),
    );
  }
}
