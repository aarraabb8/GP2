import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/widgets/backend_state.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../bookings/booking_config.dart';
import '../../bookings/widgets/booking_widgets.dart';
import '../../missions/services/location_service.dart';

/// Password rules shared by Change password and tests.
abstract final class PasswordRules {
  static bool valid(String p) => p.length >= 8 && RegExp('[A-Za-z]').hasMatch(p) && RegExp(r'\d').hasMatch(p);
}

User? _user() {
  if (DemoMode.isActive) return null;
  try {
    return Supabase.instance.client.auth.currentUser;
  } catch (_) {
    return null;
  }
}

Widget _demoNotice(BuildContext context) => DeviceOnlyBanner(
      en: 'Sign in with a real account to change this. Demo accounts exist only on this device.',
      ar: 'سجّل الدخول بحساب حقيقي لتغيير ذلك. حسابات التجربة موجودة على هذا الجهاز فقط.',
    );

// ── Edit profile ──────────────────────────────────────────────────────────

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final first = TextEditingController();
  final last = TextEditingController();
  final phone = TextEditingController();
  final user = _user();
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final m = user?.userMetadata ?? const {};
    first.text = '${m['first_name'] ?? ''}';
    last.text = '${m['last_name'] ?? ''}';
    phone.text = '${m['phone'] ?? ''}';
  }

  @override
  void dispose() {
    first.dispose();
    last.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (first.text.trim().isEmpty) return;
    setState(() => saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final ok = context.tr('Profile updated', 'تم تحديث الملف');
    try {
      await Supabase.instance.client.auth.updateUser(UserAttributes(data: {
        'first_name': first.text.trim(),
        'last_name': last.text.trim(),
        'phone': phone.text.trim(),
      }));
      messenger.showSnackBar(SnackBar(content: Text(ok)));
      nav.pop();
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on Object catch (e) {
      if (mounted) messenger.showSnackBar(SnackBar(content: Text(backendMessage(context, e))));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final enabled = user != null;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Edit profile', 'تعديل الملف الشخصي')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: !enabled || saving || first.text.trim().isEmpty ? null : _save,
          child: Text(context.tr('Save changes', 'حفظ التغييرات')),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        if (!enabled) ...[_demoNotice(context), const SizedBox(height: 12)],
        TextField(enabled: enabled, controller: first, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.tr('First name', 'الاسم الأول'))),
        const SizedBox(height: 12),
        TextField(enabled: enabled, controller: last, decoration: InputDecoration(labelText: context.tr('Last name', 'اسم العائلة'))),
        const SizedBox(height: 12),
        TextField(
          enabled: enabled,
          controller: phone,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(labelText: context.tr('Phone', 'الهاتف')),
        ),
        const SizedBox(height: 12),
        TextFormField(
          enabled: false,
          initialValue: user?.email ?? '',
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(labelText: context.tr('Email', 'البريد الإلكتروني')),
        ),
      ]),
    );
  }
}

// ── Change password ───────────────────────────────────────────────────────

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final current = TextEditingController();
  final next = TextEditingController();
  final confirm = TextEditingController();
  final user = _user();
  bool busy = false;
  bool show = false;

  @override
  void dispose() {
    current.dispose();
    next.dispose();
    confirm.dispose();
    super.dispose();
  }

  bool get _valid => current.text.isNotEmpty && PasswordRules.valid(next.text) && next.text == confirm.text && next.text != current.text;

  Future<void> _save() async {
    setState(() => busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final wrong = context.tr('Current password is incorrect.', 'كلمة المرور الحالية غير صحيحة.');
    final ok = context.tr('Password changed', 'تم تغيير كلمة المرور');
    final auth = Supabase.instance.client.auth;
    try {
      // Re-check the current password before changing it.
      try {
        await auth.signInWithPassword(email: user!.email!, password: current.text);
      } on AuthException {
        messenger.showSnackBar(SnackBar(content: Text(wrong)));
        return;
      }
      await auth.updateUser(UserAttributes(password: next.text));
      messenger.showSnackBar(SnackBar(content: Text(ok)));
      nav.pop();
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final enabled = user?.email != null;
    final mismatch = confirm.text.isNotEmpty && confirm.text != next.text;
    final weak = next.text.isNotEmpty && !PasswordRules.valid(next.text);
    InputDecoration deco(String label, {String? error}) => InputDecoration(
          labelText: label,
          errorText: error,
          suffixIcon: IconButton(
            tooltip: show ? context.tr('Hide', 'إخفاء') : context.tr('Show', 'إظهار'),
            icon: Icon(show ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => show = !show),
          ),
        );
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Change password', 'تغيير كلمة المرور')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(onPressed: !enabled || busy || !_valid ? null : _save, child: Text(context.tr('Update password', 'تحديث كلمة المرور'))),
      ]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        if (!enabled) ...[_demoNotice(context), const SizedBox(height: 12)],
        TextField(
          enabled: enabled,
          controller: current,
          obscureText: !show,
          onChanged: (_) => setState(() {}),
          decoration: deco(context.tr('Current password', 'كلمة المرور الحالية')),
        ),
        const SizedBox(height: 12),
        TextField(
          enabled: enabled,
          controller: next,
          obscureText: !show,
          onChanged: (_) => setState(() {}),
          decoration: deco(context.tr('New password', 'كلمة المرور الجديدة'),
              error: weak ? context.tr('At least 8 characters with a letter and a number', '8 أحرف على الأقل تتضمن حرفًا ورقمًا') : null),
        ),
        const SizedBox(height: 12),
        TextField(
          enabled: enabled,
          controller: confirm,
          obscureText: !show,
          onChanged: (_) => setState(() {}),
          decoration: deco(context.tr('Confirm new password', 'تأكيد كلمة المرور الجديدة'),
              error: mismatch ? context.tr('Passwords do not match', 'كلمتا المرور غير متطابقتين') : null),
        ),
      ]),
    );
  }
}

// ── Privacy & security ────────────────────────────────────────────────────

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});
  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  LocationAvailability? loc;

  @override
  void initState() {
    super.initState();
    GeolocatorLocationService.instance.availability().then((a) {
      if (mounted) setState(() => loc = a);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final locLabel = switch (loc) {
      LocationAvailability.ready => context.tr('Allowed', 'مسموح'),
      LocationAvailability.denied => context.tr('Not allowed', 'غير مسموح'),
      LocationAvailability.deniedForever => context.tr('Blocked in settings', 'محظور من الإعدادات'),
      LocationAvailability.serviceDisabled => context.tr('Location services off', 'خدمات الموقع متوقفة'),
      null => '…',
    };
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Privacy & security', 'الخصوصية والأمان')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        SectionCard(title: context.tr('Location', 'الموقع'), children: [
          KeyValueRow(context.tr('Permission', 'الإذن'), locLabel),
          Text(context.tr('Used for Emergency, Discovery Missions and suggesting a place. Never shared publicly.',
              'يُستخدم للطوارئ ومهام الاستكشاف واقتراح الأماكن. لا يُشارك علنًا أبدًا.'),
              style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
          const SizedBox(height: 8),
          kIsWeb
              // Browsers have no settings page an app can open.
              ? Text(
                  context.tr('To change it, use the lock icon in the address bar.', 'لتغييره استخدم رمز القفل في شريط العنوان.'),
                  style: JsType.of(context, JsText.bodyS, color: c.textSecondary),
                )
              : OutlinedButton(onPressed: GeolocatorLocationService.instance.openAppSettings, child: Text(context.tr('Open settings', 'فتح الإعدادات'))),
        ]),
        const SizedBox(height: 12),
        SectionCard(title: context.tr('Your photos', 'صورك'), children: [
          Text(context.tr('Discovery Mission photos stay private: they appear only in your own Trip History and are never shown publicly.',
              'تبقى صور مهام الاستكشاف خاصة: تظهر في سجل رحلاتك فقط ولا تُعرض علنًا.'),
              style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
        ]),
        const SizedBox(height: 12),
        SectionCard(
          title: context.tr('Delete account', 'حذف الحساب'),
          trailing: ConfigTag(context.tr('Not available yet', 'غير متاح بعد')),
          children: [
            Text(context.tr('You can’t delete your account from the app yet.',
                'لا يمكنك حذف حسابك من التطبيق بعد.'),
                style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
          ],
        ),
      ]),
    );
  }
}

// ── Help & support ────────────────────────────────────────────────────────

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static const _faq = [
    ('How do group trips work?', 'كيف تعمل الرحلات الجماعية؟',
        'A guide publishes a trip with a fixed number of seats. You reserve seats until it is full.',
        'ينشر المرشد رحلة بعدد مقاعد محدد، وتحجز مقاعدك حتى تكتمل.'),
    ('What does a private guide cost?', 'كم يكلّف المرشد الخاص؟',
        'The guide fee starts from JOD 20. Transport and food are optional and priced by the provider.',
        'تبدأ أجرة المرشد من 20 د.أ. المواصلات والطعام اختيارية ويحدّد المزوّد أسعارها.'),
    ('How do I cancel?', 'كيف ألغي حجزي؟',
        'Open My bookings, choose the booking and tap Cancel booking. You see the fee and refund before confirming.',
        'افتح حجوزاتي واختر الحجز ثم اضغط إلغاء الحجز. سترى الرسوم والاسترداد قبل التأكيد.'),
    ('Is payment taken in the app?', 'هل يتم الدفع داخل التطبيق؟',
        'Not yet. No payment provider is connected, so the app never charges you.',
        'ليس بعد. لا يوجد مزوّد دفع مربوط، لذا لا يخصم التطبيق أي مبلغ.'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final email = BookingConfig.current.supportEmail;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Help & support', 'المساعدة والدعم')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        for (final (qEn, qAr, aEn, aAr) in _faq)
          Card(
            elevation: 0,
            color: c.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
            child: ExpansionTile(
              shape: const Border(),
              title: Text(context.tr(qEn, qAr), style: JsType.of(context, JsText.labelL)),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [Text(context.tr(aEn, aAr), style: JsType.of(context, JsText.bodyM, color: c.textSecondary))],
            ),
          ),
        const SizedBox(height: 12),
        SectionCard(title: context.tr('Contact us', 'تواصل معنا'), children: [
          if (email == null)
            Align(alignment: AlignmentDirectional.centerStart, child: ConfigTag(context.tr('No support email yet', 'لا يوجد بريد دعم بعد')))
          else
            SelectableText(email, style: JsType.of(context, JsText.labelL)),
          const SizedBox(height: 6),
          Text(context.tr('In an emergency call 911.', 'في حالات الطوارئ اتصل بـ 911.'), style: JsType.of(context, JsText.bodyS, color: c.danger)),
        ]),
      ]),
    );
  }
}

// ── Send feedback ─────────────────────────────────────────────────────────

class SendFeedbackScreen extends StatefulWidget {
  const SendFeedbackScreen({super.key});
  @override
  State<SendFeedbackScreen> createState() => _SendFeedbackScreenState();
}

class _SendFeedbackScreenState extends State<SendFeedbackScreen> {
  static const _topicsEn = ['Idea', 'Problem', 'Booking', 'Content', 'Other'];
  static const _topicsAr = ['فكرة', 'مشكلة', 'الحجز', 'المحتوى', 'أخرى'];
  int topic = 0;
  final text = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final ok = context.tr('Thank you — feedback sent', 'شكرًا — تم إرسال ملاحظاتك');
    final failed = context.tr('Feedback could not be sent. Check your connection and try again. Your text is kept here.',
        'تعذّر إرسال الملاحظات. تأكد من الاتصال وجرّب مرة ثانية. نصّك محفوظ هنا.');
    final signIn = context.tr('Your sign-in has ended. Sign in again, then send. Your text is kept here.',
        'انتهى تسجيل دخولك. سجّل الدخول مرة ثانية وبعدها ابعث. نصّك محفوظ هنا.');
    final user = _user();
    try {
      if (user == null) throw const AuthException('signed_out');
      await Supabase.instance.client.from('app_feedback').insert({
        'user_id': user.id,
        'topic': _topicsEn[topic].toLowerCase(),
        'message': text.text.trim(),
      });
      messenger.showSnackBar(SnackBar(content: Text(ok)));
      nav.pop();
    } on AuthException {
      messenger.showSnackBar(SnackBar(content: Text(signIn)));
    } on PostgrestException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.code == 'PGRST301' || e.code == '401' ? signIn : failed)));
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Send feedback', 'أرسل ملاحظاتك')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(onPressed: busy || text.text.trim().length < 10 ? null : _send, child: Text(context.tr('Send', 'إرسال'))),
      ]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < _topicsEn.length; i++)
            ChoiceChip(label: Text(context.tr(_topicsEn[i], _topicsAr[i])), selected: topic == i, onSelected: (_) => setState(() => topic = i)),
        ]),
        const SizedBox(height: 16),
        TextField(
          controller: text,
          maxLines: 8,
          maxLength: 2000,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: context.tr('Your feedback', 'ملاحظاتك'),
            helperText: context.tr('At least 10 characters', '10 أحرف على الأقل'),
          ),
        ),
      ]),
    );
  }
}

// ── About & terms ─────────────────────────────────────────────────────────

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('About JordanSide', 'عن JordanSide')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        JsLabel('JordanSide', role: JsText.display),
        const SizedBox(height: 8),
        Text(
          context.tr('A Jordan travel companion: local guides, group trips, hidden places and a digital passport of the places you visit. '
              'Built as a graduation project at Applied Science Private University, Amman.',
              'رفيق سفر في الأردن: مرشدون محليون، رحلات جماعية، أماكن خفية، وجواز رقمي للأماكن التي تزورها. '
              'طُوّر كمشروع تخرّج في جامعة العلوم التطبيقية الخاصة، عمّان.'),
          style: JsType.of(context, JsText.bodyM, color: c.textSecondary),
        ),
        const SizedBox(height: 16),
        SectionCard(children: [
          KeyValueRow(context.tr('Version', 'الإصدار'), '1.0.0'),
          KeyValueRow(context.tr('Fonts', 'الخطوط'), 'Readex Pro · Reem Kufi · Cormorant Garamond (OFL)'),
        ]),
      ]),
    );
  }
}

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Terms & conditions', 'الشروط والأحكام')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Align(alignment: AlignmentDirectional.centerStart, child: ConfigTag(context.tr('Legal text to be provided', 'النص القانوني قيد الإعداد'))),
        const SizedBox(height: 12),
        Text(
          context.tr('The Terms & Conditions and Privacy Policy will be published here once they are approved. '
              'Until then, no payment is taken in the app and bookings saved on your device are not confirmed by JordanSide.',
              'ستُنشر الشروط والأحكام وسياسة الخصوصية هنا بعد اعتمادها. '
              'وحتى ذلك الحين لا يتم أي دفع داخل التطبيق، والحجوزات المحفوظة على جهازك غير مؤكَّدة من JordanSide.'),
          style: JsType.of(context, JsText.bodyM, color: c.textSecondary),
        ),
      ]),
    );
  }
}
