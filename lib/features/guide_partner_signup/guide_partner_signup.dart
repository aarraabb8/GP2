import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/widgets/js_back_button.dart';
import '../../core/widgets/js_components.dart';
import '../../core/theme/js_palette.dart';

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

// JordanSide A3 – Guide & Partner sign-up (UI and local demo flow).
// No API calls, admin approval, or remote document uploads are performed.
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
  });

  final SignupRole role;
  final VoidCallback? onBackToSignIn;

  @override
  State<GuidePartnerSignupScreen> createState() =>
      _GuidePartnerSignupScreenState();
}

/// Arabic for every fixed text in guide and partner sign-up. Values that are
/// saved (service names, document names) stay English; only the display
/// is translated, through [_GuidePartnerSignupScreenState._t].
const Map<String, String> _signupAr = {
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
  'Once guide sign-up is connected, an admin will review your application. You can publish trips after approval.':
      'عند ربط تسجيل المرشدين، ستراجع الإدارة طلبك. يمكنك نشر الرحلات بعد الاعتماد.',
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

  @override
  void initState() {
    super.initState();
    draft = SignupDraft(widget.role);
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
            ? ['jpg', 'jpeg', 'png', 'webp']
            : (key == 'Portfolio photos or videos'
                  ? ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'mp4', 'mov']
                  : ['pdf', 'jpg', 'jpeg', 'png', 'webp']),
        withData: false,
      );

      if (!mounted || result == null || result.files.isEmpty) return;

      setState(() {
        if (photo) {
          draft.photoName = result.files.single.name;
        } else {
          draft.documents[key] = result.files.single;
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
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
        SnackBar(content: Text(_t('Select at least one service'))),
      );
      return;
    }

    if (step == lastStep) {
      final required = guide
          ? ['National ID', 'Portfolio photos or videos']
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
          SnackBar(content: Text(context.tr('Please upload: ${missing.join(', ')}', 'يُرجى رفع: ${missing.map(_t).join('، ')}'))),
        );
        return;
      }

      setState(() => draft.status = ApplicationStatus.pending);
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
        ? 'Not sent yet'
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
        ? 'Saved on this device only'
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
                          ? _t('APPLICATION NOT SENT')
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
                    onPressed: pending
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
                          ? 'Back to sign in'
                          : changes
                          ? 'Resubmit documents'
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
              : 'Guide and partner sign-up is not connected to JordanSide yet, so nothing was sent to an admin and no one will review it. Your answers stay on this device.'),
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
