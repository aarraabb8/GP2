import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/widgets/js_back_button.dart';
import '../../core/widgets/v5_kit.dart';
import '../../core/widgets/js_components.dart';
import '../../core/theme/js_palette.dart';
import '../../core/data/backend.dart';
import 'data/registration_remote.dart';

part 'models/signup_draft.dart';
part 'screens/guide_profile_screen.dart';
part 'screens/guide_services_screen.dart';
part 'screens/guide_verification_screen.dart';
part 'screens/partner_type_screen.dart';
part 'screens/partner_details_screen.dart';
part 'screens/partner_service_pricing_screen.dart';
part 'screens/partner_documents_screen.dart';
part 'screens/guide_under_review_screen.dart';
part 'screens/guide_not_approved_screen.dart';
part 'screens/guide_resubmit_documents_screen.dart';
part 'screens/partner_under_review_screen.dart';
part 'screens/partner_action_required_screen.dart';

// JordanSide A3 – Guide & Partner sign-up. "Submit for review" uploads the
// documents and sends the application to the server (RegistrationRemote) for a
// signed-in account; the admin decides in admin_web and the applicant is notified.
Color get _bg => JsPalette.canvas;
Color get _ink => JsPalette.text;
Color get _clay => JsPalette.primary;
Color get _muted => JsPalette.muted;
Color get _line => JsPalette.border;
Color get _sand => JsPalette.surfaceAlt;

/// Entry points: GuidePartnerSignupScreen(role: SignupRole.guide) or partner.
class GuidePartnerSignupScreen extends StatefulWidget {
  const GuidePartnerSignupScreen({
    super.key,
    required this.role,
    this.onBackToSignIn,
    this.remote = const SupabaseRegistrationRemote(),
  });

  final SignupRole role;
  final VoidCallback? onBackToSignIn;
  final RegistrationRemote remote;

  @override
  State<GuidePartnerSignupScreen> createState() =>
      _GuidePartnerSignupScreenState();
}

/// Arabic for every fixed text in guide and partner sign-up. Values that are
/// saved (service names, document names) stay English; only the display
/// is translated, through [_GuidePartnerSignupScreenState._t].
const Map<String, String> _signupAr = {
  'Approved': 'معتمد',
  'Under review': 'قيد المراجعة',
  'Sent to JordanSide': 'أُرسل إلى جوردن سايد',
  'APPLICATION SENT': 'تم إرسال الطلب',
  'Sending…': 'جارٍ الإرسال…',
  'Application approved': 'تم اعتماد الطلب',
  'Application sent': 'تم إرسال الطلب',
  'An admin approved your application. Open provider mode from your Account.': 'اعتمد المشرف طلبك. افتح وضع المزوّد من حسابك.',
  'Done': 'تم',
  'An admin checks these documents before approving your account.': 'تراجع الإدارة هذه الوثائق قبل اعتماد حسابك.',
  'These details go to the admin with your documents. Travellers do not see them yet.':
      'تُرسل هذه التفاصيل إلى الإدارة مع وثائقك. لا يراها المسافرون بعد.',
  'Your application was sent, but the server cannot keep the service details yet.': 'أُرسل طلبك، لكن الخادم لا يستطيع حفظ تفاصيل الخدمة بعد.',
  'The photo must be JPEG, PNG or WebP, up to 5 MB.': 'يجب أن تكون الصورة JPEG أو PNG أو WebP وبحجم 5 ميغابايت كحد أقصى.',
  'This becomes your public profile photo.': 'ستصبح هذه صورتك الشخصية الظاهرة للجميع.',
  'Tourist guide licence': 'رخصة مرشد سياحي',
  'An admin at JordanSide reviews your profile and documents. You get a notification with the decision.': 'سيراجع مشرف في جوردن سايد ملفك ووثائقك. سيصلك إشعار بالقرار.',
  'The file is larger than 10 MB. Choose a smaller one.': 'حجم الملف أكبر من 10 ميغابايت. اختر ملفاً أصغر.',
  'Choose the documents again, then send.': 'اختر الوثائق مرة أخرى، ثم أرسل.',
  'You already have an application waiting for review.': 'لديك طلب ينتظر المراجعة بالفعل.',
  'Sign in or create an account first, then send the application. Your answers stay on this page until you leave it.': 'سجّل الدخول أو أنشئ حساباً أولاً، ثم أرسل الطلب. تبقى إجاباتك في هذه الصفحة حتى تغادرها.',
  'Nothing was sent to an admin yet. Your answers stay on this device.': 'لم يُرسل شيء إلى المشرف بعد. تبقى إجاباتك على هذا الجهاز.',
  'No connection. Your answers are kept; try again.': 'لا يوجد اتصال. إجاباتك محفوظة؛ حاول مرة أخرى.',
  'The server could not take the application. Try again later.': 'تعذّر على الخادم استلام الطلب. حاول لاحقاً.',
  'No reason was given.': 'لم يُذكر سبب.',
  'Not sent yet': 'لم يُرسَل بعد',
  'Not approved': 'لم يُعتمد',
  'Action required': 'مطلوب إجراء',
  'Become a guide': 'انضم كمرشد',
  'Guide services': 'خدمات المرشد',
  'Guide verification': 'التحقق من المرشد',
  'Become a partner': 'انضم كشريك',
  'Partner details': 'بيانات الشريك',
  'Service & pricing': 'الخدمة والسعر',
  'Partner documents': 'وثائق الشريك',
  'Saved on this device only': 'محفوظ على هذا الجهاز فقط',
  'Please review the admin feedback': 'يُرجى مراجعة ملاحظات الإدارة',
  'Tell travelers who you are': 'عرّف المسافرين بنفسك',
  'Choose the services you can offer': 'اختر الخدمات التي تقدّمها',
  'Verify your identity before approval': 'أثبت هويتك قبل الاعتماد',
  'Choose the kind of service you provide': 'اختر نوع الخدمة التي تقدّمها',
  'How can travelers reach you?': 'كيف يتواصل معك المسافرون؟',
  'Describe the service and its price': 'صِف الخدمة وسعرها',
  'Upload documents for your service': 'ارفع وثائق خدمتك',
  'PROFILE': 'الملف الشخصي',
  'SERVICES': 'الخدمات',
  'DOCUMENTS': 'الوثائق',
  'SERVICE TYPE': 'نوع الخدمة',
  'CONTACT': 'التواصل',
  'LISTING': 'العرض',
  'VERIFICATION': 'التحقق',
  'APPLICATION NOT SENT': 'الطلب لم يُرسَل',
  'APPLICATION UPDATE': 'تحديث الطلب',
  'Back': 'رجوع',
  'Back to sign in': 'العودة إلى تسجيل الدخول',
  'Resubmit documents': 'أعد إرسال الوثائق',
  'Submit for review': 'إرسال للمراجعة',
  'Continue': 'متابعة',
  'Required field': 'حقل مطلوب',
  'Upload': 'رفع',
  'Replace': 'استبدال',
  'Required': 'مطلوب',
  'Optional': 'اختياري',
  'Application needs changes': 'الطلب بحاجة إلى تعديلات',
  'Documents need changes': 'الوثائق بحاجة إلى تعديلات',
  'Application not sent': 'لم يُرسَل الطلب',
  'Please review the feedback and resubmit.': 'يُرجى مراجعة الملاحظات وإعادة الإرسال.',
  'Guide and partner sign-up is not connected to JordanSide yet, so nothing was sent to an admin and no one will review it. Your answers stay on this device.':
      'تسجيل المرشدين والشركاء غير مرتبط بـ JordanSide بعد، لذلك لم يُرسَل شيء إلى الإدارة ولن يراجعه أحد. تبقى إجاباتك على هذا الجهاز.',
  'ADMIN FEEDBACK': 'ملاحظات الإدارة',
  'Please upload a clearer document.': 'يُرجى رفع نسخة أوضح من الوثيقة.',
  'Could not select file. Please try again.': 'تعذّر اختيار الملف. حاول مرة أخرى.',
  'Select at least one service': 'اختر خدمة واحدة على الأقل',
  'PERSONAL INFORMATION': 'المعلومات الشخصية',
  'Full name': 'الاسم الكامل',
  'Enter your full name': 'أدخل اسمك الكامل',
  'Profile photo': 'الصورة الشخصية',
  'Choose a photo to upload': 'اختر صورة لرفعها',
  'Short bio': 'نبذة قصيرة',
  'A short introduction about yourself': 'تعريف قصير بنفسك',
  'GUIDE EXPERTISE': 'خبرات المرشد',
  'Languages spoken': 'اللغات التي تتحدثها',
  'Arabic, English': 'العربية، الإنجليزية',
  'Specialties': 'مجالات التخصص',
  'Hiking, history, local culture': 'المشي، التاريخ، الثقافة المحلية',
  'WHAT DO YOU OFFER?': 'ماذا تقدّم؟',
  'Guided experiences': 'تجارب بإرشاد',
  'Local food experiences': 'تجارب الطعام المحلي',
  'Transport service': 'خدمة نقل',
  'Personalized trips & local guiding': 'رحلات مخصصة وإرشاد محلي',
  'Cultural and traditional cuisine': 'مطبخ ثقافي وتقليدي',
  'Optional additional service': 'خدمة إضافية اختيارية',
  'You can add service details and prices when you create your trip listings.':
      'يمكنك إضافة تفاصيل الخدمة والأسعار عند إنشاء عروض رحلاتك.',
  'AVAILABILITY': 'التوفّر',
  'Preferred guiding area': 'منطقة الإرشاد المفضلة',
  'Petra, Wadi Rum, Ajloun...': 'البترا، وادي رم، عجلون...',
  'Languages for trips': 'لغات الرحلات',
  'Select your languages': 'اختر لغاتك',
  'IDENTITY AND PORTFOLIO': 'الهوية ونماذج الأعمال',
  'National ID': 'الهوية الوطنية',
  'Portfolio photos or videos': 'صور أو مقاطع من أعمالك',
  'Certifications': 'الشهادات',
  'An admin reviews your application. You can publish trips after approval.':
      'تراجع الإدارة طلبك. يمكنك نشر الرحلات بعد الاعتماد.',
  'Transport company': 'شركة نقل',
  'Independent driver': 'سائق مستقل',
  'Food vendor': 'مزوّد طعام',
  'Home cook': 'طاهٍ منزلي',
  'Fleet and professional drivers': 'أسطول وسائقون محترفون',
  'Own vehicle': 'مركبة خاصة',
  'Registered kitchen or restaurant': 'مطبخ أو مطعم مسجّل',
  'Home kitchen': 'مطبخ منزلي',
  'You will only be asked for documents relevant to your selected service type.':
      'سيُطلب منك فقط ما يخص نوع الخدمة التي اخترتها من وثائق.',
  'BUSINESS INFORMATION': 'معلومات النشاط',
  'Contact name': 'اسم جهة التواصل',
  'Phone number': 'رقم الهاتف',
  'Email address': 'البريد الإلكتروني',
  'Service or business name': 'اسم الخدمة أو النشاط',
  'Enter the service name': 'أدخل اسم الخدمة',
  'Operating area': 'منطقة العمل',
  'Amman, Petra, Wadi Rum...': 'عمّان، البترا، وادي رم...',
  'SERVICE INFORMATION': 'معلومات الخدمة',
  'Service title': 'عنوان الخدمة',
  'Private driver in Petra': 'سائق خاص في البترا',
  'Home-cooked mansaf': 'منسف بيتي',
  'Per plate / per person': 'لكل طبق / لكل شخص',
  'Service description': 'وصف الخدمة',
  'What is included in your service?': 'ماذا تشمل خدمتك؟',
  'Price (JOD)': 'السعر (د.أ)',
  'Enter your price': 'أدخل السعر',
  'Pricing unit': 'وحدة التسعير',
  'Per trip / per person / per hour': 'لكل رحلة / لكل شخص / لكل ساعة',
  'Food vendors can list menu items and prices. Drivers can list their transport services.':
      'يمكن لمزوّدي الطعام إدراج أصناف القائمة وأسعارها، ويمكن للسائقين إدراج خدمات النقل.',
  'FOR TRANSPORT PROVIDERS': 'لمزوّدي النقل',
  'FOR FOOD PROVIDERS': 'لمزوّدي الطعام',
  'Driver license': 'رخصة القيادة',
  'Vehicle registration': 'رخصة المركبة',
  'Vehicle insurance': 'تأمين المركبة',
  'Business registration': 'السجل التجاري',
  'Food safety certificate': 'شهادة سلامة الغذاء',
  'Food partners: show business or food-safety documents when required by the admin.':
      'شركاء الطعام: قدّموا وثائق النشاط أو سلامة الغذاء عند طلب الإدارة.',
  'Food partners may be asked for business or food-safety documents by the admin.':
      'قد تطلب الإدارة من شركاء الطعام وثائق النشاط أو سلامة الغذاء.',
};

class _GuidePartnerSignupScreenState extends State<GuidePartnerSignupScreen> {
  /// Fixed sign-up text in the app language; unknown text (a file name)
  /// is shown as it is.
  String _t(String en) => context.tr(en, _signupAr[en]);

  late final SignupDraft draft;
  final formKey = GlobalKey<FormState>();

  int step = 0;
  bool resubmitting = false;

  /// After the first Continue, errors update as the user types.
  bool triedContinue = false;

  void _refresh(VoidCallback update) => setState(update);

  /// The application reached the server.
  bool sent = false;

  /// Why the last send failed, when it did.
  BackendIssue? sendIssue;
  bool sending = false;
  RegistrationState? serverState;

  @override
  void initState() {
    super.initState();
    draft = SignupDraft(widget.role);
    if (Backend.isSignedIn) _loadLatest();
  }

  /// A signed-in user who already applied sees where the request stands.
  Future<void> _loadLatest() async {
    try {
      final latest = await widget.remote.latest();
      if (!mounted || latest == null) return;
      setState(() {
        serverState = latest.state;
        sent = true;
        // The new documents go to the same kind of service as before.
        if (!guide) {
          draft.partnerKind = latest.type == ApplicantType.food ? PartnerKind.foodVendor : PartnerKind.independentDriver;
        }
        if (latest.state == RegistrationState.rejected) {
          draft.status = ApplicationStatus.changesRequested;
          draft.adminFeedback = latest.reason?.trim().isNotEmpty == true ? latest.reason! : 'No reason was given.';
        } else {
          draft.status = ApplicationStatus.pending;
        }
      });
    } on BackendFailure {
      // Nothing known: the form stays open.
    }
  }

  ApplicantType get _applicantType => guide
      ? ApplicantType.guide
      : switch (draft.partnerKind) {
          PartnerKind.foodVendor || PartnerKind.homeCook => ApplicantType.food,
          _ => ApplicantType.transport,
        };

  static List<String> _list(TextEditingController c) =>
      c.text.split(RegExp(r'[,،]')).map((x) => x.trim()).where((x) => x.isNotEmpty).toList();

  /// What the server stores.
  RegistrationApplication? _application() {
    final files = <RegistrationFile>[];
    for (final e in draft.documents.entries) {
      final bytes = e.value.bytes;
      if (bytes == null) return null;
      files.add(RegistrationFile(kind: e.key, fileName: e.value.name, bytes: bytes));
    }
    if (draft.photo case final p? when p.bytes == null) return null;
    final name = draft.businessName.text.trim().isNotEmpty ? draft.businessName.text.trim() : draft.contactName.text.trim();
    return RegistrationApplication(
      type: _applicantType,
      files: files,
      bio: draft.bio.text.trim(),
      languages: {..._list(draft.languages), ..._list(draft.tripLanguages)}.toList(),
      specialities: _list(draft.specialties),
      regions: _list(draft.preferredArea),
      offersFood: draft.services.contains('Local food experiences'),
      offersTransport: draft.services.contains('Transport service'),
      businessName: name,
      region: draft.operatingArea.text.trim(),
      photo: draft.photo == null ? null : RegistrationFile(kind: 'Profile photo', fileName: draft.photo!.name, bytes: draft.photo!.bytes!),
      details: {
        for (final (key, value) in guide
            ? [('full_name', draft.fullName)]
            : [
                ('contact_name', draft.contactName),
                ('phone', draft.phone),
                ('email', draft.email),
                ('service_title', draft.serviceTitle),
                ('service_description', draft.serviceDescription),
                ('price_jod', draft.price),
                ('pricing_unit', draft.pricingUnit),
              ])
          if (value.text.trim().isNotEmpty) key: value.text.trim(),
        if (!guide) 'service_kind': draft.partnerKind.name,
      },
    );
  }

  Future<void> _send() async {
    final application = _application();
    if (application == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, margin: jsAboveButton, content: Text(_t('Choose the documents again, then send.'))),
      );
      return;
    }
    setState(() => sending = true);
    try {
      final complete = await widget.remote.submit(application);
      if (!mounted) return;
      if (!complete) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, margin: jsAboveButton, content: Text(_t('Your application was sent, but the server cannot keep the service details yet.'))),
        );
      }
      setState(() {
        sending = false;
        sent = true;
        sendIssue = null;
        serverState = RegistrationState.pending;
        resubmitting = false;
        draft.status = ApplicationStatus.pending;
      });
    } on BackendFailure catch (e) {
      if (!mounted) return;
      setState(() {
        sending = false;
        sent = false;
        sendIssue = e.issue;
        // Signed out: show the "sign in first" page; the answers stay here.
        if (e.issue == BackendIssue.signedOut) draft.status = ApplicationStatus.pending;
      });
      if (e.issue == BackendIssue.signedOut) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating, margin: jsAboveButton,
        content: Text(e.issue == BackendIssue.refused && e.message != null
            ? _t(e.message!)
            : e.issue == BackendIssue.offline
                ? _t('No connection. Your answers are kept; try again.')
                : _t('The server could not take the application. Try again later.')),
      ));
    }
  }

  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  bool get guide => widget.role == SignupRole.guide;
  int get lastStep => guide ? 2 : 3;

  Future<void> pickDocument(String key, {bool photo = false}) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: photo
            ? profilePhotoTypes
            // The server's documents bucket takes only PDF, JPEG and PNG.
            : registrationFileTypes,
        withData: true,
      );

      if (!mounted || result == null || result.files.isEmpty) return;

      final picked = result.files.single;
      if (picked.size > (photo ? profilePhotoMaxBytes : registrationMaxBytes)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, margin: jsAboveButton, content: Text(_t(photo ? 'The photo must be JPEG, PNG or WebP, up to 5 MB.' : 'The file is larger than 10 MB. Choose a smaller one.'))),
        );
        return;
      }
      setState(() {
        if (photo) {
          draft.photoName = picked.name;
          draft.photo = picked;
        } else {
          draft.documents[key] = result.files.single;
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating, margin: jsAboveButton,
            content: Text(_t('Could not select file. Please try again.')),
          ),
        );
      }
    }
  }

  void next() {
    if (!triedContinue) setState(() => triedContinue = true);
    if (!(formKey.currentState?.validate() ?? true)) return;

    if (guide && step == 1 && draft.services.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, margin: jsAboveButton, content: Text(_t('Select at least one service'))),
      );
      return;
    }

    if (step == lastStep) {
      final required = guide
          ? ['National ID', 'Tourist guide licence', 'Portfolio photos or videos']
          : (draft.partnerKind == PartnerKind.independentDriver
                ? [
                    'National ID',
                    'Driver license',
                    'Vehicle registration',
                    'Vehicle insurance',
                  ]
                : ['National ID']);

      final missing = required
          .where((key) => !draft.documents.containsKey(key))
          .toList();

      if (missing.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, margin: jsAboveButton, content: Text(context.tr('Please upload: ${missing.join(', ')}', 'يُرجى رفع: ${missing.map(_t).join('، ')}'))),
        );
        return;
      }

      _send();
    } else {
      setState(() => step++);
    }
  }

  void back() {
    if (draft.status == ApplicationStatus.changesRequested) {
      setState(() {
        draft.status = ApplicationStatus.editing;
        step = lastStep;
        resubmitting = true;
      });
    } else if (draft.status == ApplicationStatus.pending) {
      backToSignIn();
    } else if (step > 0) {
      setState(() => step--);
    } else {
      Navigator.maybePop(context);
    }
  }

  void backToSignIn() {
    if (widget.onBackToSignIn != null) {
      widget.onBackToSignIn!();
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = draft.status == ApplicationStatus.pending;
    final changes = draft.status == ApplicationStatus.changesRequested;

    final title = pending
        ? (sent ? (serverState == RegistrationState.approved ? 'Approved' : 'Under review') : 'Not sent yet')
        : changes
        ? (guide ? 'Not approved' : 'Action required')
        : guide
        ? ['Become a guide', 'Guide services', 'Guide verification'][step]
        : [
            'Become a partner',
            'Partner details',
            'Service & pricing',
            'Partner documents',
          ][step];

    final subtitle = pending
        ? (sent ? 'Sent to JordanSide' : 'Saved on this device only')
        : changes
        ? 'Please review the admin feedback'
        : guide
        ? [
            'Tell travelers who you are',
            'Choose the services you can offer',
            'Verify your identity before approval',
          ][step]
        : [
            'Choose the kind of service you provide',
            'How can travelers reach you?',
            'Describe the service and its price',
            'Upload documents for your service',
          ][step];

    final stepName = guide
        ? ['PROFILE', 'SERVICES', 'DOCUMENTS'][step]
        : ['SERVICE TYPE', 'CONTACT', 'LISTING', 'VERIFICATION'][step];
    final stepLabel = context.tr(
      'STEP ${step + 1} OF ${lastStep + 1} · $stepName',
      'الخطوة ${step + 1} من ${lastStep + 1} · ${_t(stepName)}',
    );

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: _t('Back'),
                    child: InkWell(
                      onTap: back,
                      borderRadius: BorderRadius.circular(25),
                      child: CircleAvatar(
                        radius: 19,
                        backgroundColor: _ink,
                        // The circle uses the text colour, so the arrow takes
                        // the surface colour to stay visible in light and dark.
                        child: JsBackIcon(color: JsPalette.surface, size: 20),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _t(title),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: _ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 38),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: formKey,
                autovalidateMode: triedContinue ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                  children: [
                    Text(
                      pending
                          // Nothing is sent yet, so it must not say "submitted".
                          ? _t(sent ? 'APPLICATION SENT' : 'APPLICATION NOT SENT')
                          : changes
                          ? _t('APPLICATION UPDATE')
                          : stepLabel,
                      style: TextStyle(
                        color: _clay,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _t(subtitle),
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    if (!pending && !changes)
                      Divider(color: _line, height: 1),
                    const SizedBox(height: 18),
                    if (pending)
                      (guide ? _guideUnderReview() : _partnerUnderReview())
                    else if (changes)
                      (guide ? _guideNotApproved() : _partnerActionRequired())
                    else if (guide) ...[
                      if (step == 0) _guideProfile(),
                      if (step == 1) _guideServices(),
                      if (step == 2)
                        (resubmitting
                            ? _guideResubmitDocuments()
                            : _guideDocuments()),
                    ] else ...[
                      if (step == 0) _partnerType(),
                      if (step == 1) _partnerContact(),
                      if (step == 2) _partnerListing(),
                      if (step == 3) _partnerDocuments(),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              color: JsPalette.surface,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  height: 51,
                  child: ElevatedButton(
                    onPressed: sending
                        ? null
                        : pending
                        ? backToSignIn
                        : changes
                        ? () => setState(() {
                            draft.status = ApplicationStatus.editing;
                            step = lastStep;
                            resubmitting = true;
                          })
                        : next,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _ink,
                      foregroundColor: JsPalette.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      _t(pending
                          ? (Backend.isSignedIn ? 'Done' : 'Back to sign in')
                          : changes
                          ? 'Resubmit documents'
                          : sending
                          ? 'Sending…'
                          : step == lastStep
                          ? 'Submit for review'
                          : 'Continue'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      _t(title),
      style: TextStyle(
        color: _clay,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: .4,
      ),
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller,
    String hint, {
    int lines = 1,
    bool required = true,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _t(label),
          style: TextStyle(
            fontSize: 12,
            color: _ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          maxLines: lines,
          keyboardType: keyboard,
          style: TextStyle(fontSize: 13, color: _ink),
          validator: (value) => required && (value?.trim().isEmpty ?? true)
              ? _t('Required field')
              : null,
          decoration: InputDecoration(
            hintText: _t(hint),
            hintStyle: TextStyle(fontSize: 12, color: _muted),
            filled: true,
            fillColor: JsPalette.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _line),
              borderRadius: BorderRadius.circular(11),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _clay),
              borderRadius: BorderRadius.circular(11),
            ),
            errorBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: Colors.red),
              borderRadius: BorderRadius.circular(11),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: Colors.red),
              borderRadius: BorderRadius.circular(11),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _note(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: _sand,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      _t(text),
      style: TextStyle(fontSize: 11, color: _muted, height: 1.4),
    ),
  );

  Widget _uploadBox(String label, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(11),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
      decoration: BoxDecoration(
        color: JsPalette.surface,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _t(label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
          Text(
            _t('Upload'),
            style: TextStyle(
              color: _clay,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _document(String title, {bool required = true}) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: InkWell(
      onTap: () => pickDocument(title),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: JsPalette.surface,
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _t(title),
                    style: TextStyle(
                      color: _ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    draft.documents[title]?.name ??
                        _t(required ? 'Required' : 'Optional'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _muted, fontSize: 10),
                  ),
                ],
              ),
            ),
            Text(
              _t(draft.documents.containsKey(title) ? 'Replace' : 'Upload'),
              style: TextStyle(
                color: _clay,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _statusContent(bool rejected) => Padding(
    padding: const EdgeInsets.only(top: 48),
    child: Column(
      children: [
        CircleAvatar(
          radius: 43,
          backgroundColor: rejected ? JsPalette.dangerBg : _sand,
          child: Icon(
            rejected
                ? (guide ? Icons.close : Icons.priority_high)
                : Icons.schedule,
            size: 34,
            color: rejected ? JsPalette.danger : _clay,
          ),
        ),
        const SizedBox(height: 25),
        Text(
          _t(rejected
              ? (guide ? 'Application needs changes' : 'Documents need changes')
              : sent
              ? (serverState == RegistrationState.approved ? 'Application approved' : 'Application sent')
              : 'Application not sent'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _ink,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _t(rejected
              ? 'Please review the feedback and resubmit.'
              // Sign-up has no backend yet: say so instead of promising a review.
              : sent
              ? (serverState == RegistrationState.approved
                  ? 'An admin approved your application. Open provider mode from your Account.'
                  : 'An admin at JordanSide reviews your profile and documents. You get a notification with the decision.')
              : sendIssue == BackendIssue.signedOut
              ? 'Sign in or create an account first, then send the application. Your answers stay on this page until you leave it.'
              : 'Nothing was sent to an admin yet. Your answers stay on this device.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 12, height: 1.5),
        ),
        if (rejected) ...[
          const SizedBox(height: 30),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: JsPalette.surface,
              border: Border.all(color: _line),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t('ADMIN FEEDBACK'),
                  style: TextStyle(
                    color: _clay,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  _t(draft.adminFeedback),
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
