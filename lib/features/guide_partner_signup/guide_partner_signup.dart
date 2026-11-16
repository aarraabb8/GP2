import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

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
const _bg = Color(0xFFF8F5EE);
const _ink = Color(0xFF292724);
const _clay = Color(0xFFB75A3C);
const _muted = Color(0xFF8B857B);
const _line = Color(0xFFE6DED1);
const _sand = Color(0xFFEDE3D2);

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

class _GuidePartnerSignupScreenState extends State<GuidePartnerSignupScreen> {
  late final SignupDraft draft;
  final formKey = GlobalKey<FormState>();

  int step = 0;
  bool resubmitting = false;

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
          const SnackBar(
            content: Text('Could not select file. Please try again.'),
          ),
        );
      }
    }
  }

  void next() {
    if (!(formKey.currentState?.validate() ?? true)) return;

    if (guide && step == 1 && draft.services.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one service')),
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
          SnackBar(content: Text('Please upload: ${missing.join(', ')}')),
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
        ? 'Under review'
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
        ? (guide
              ? 'Your guide profile is being checked'
              : 'Your partner profile is being checked')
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

    final stepLabel = guide
        ? 'STEP ${step + 1} OF 3 · ${['PROFILE', 'SERVICES', 'DOCUMENTS'][step]}'
        : 'STEP ${step + 1} OF 4 · ${['SERVICE TYPE', 'CONTACT', 'LISTING', 'VERIFICATION'][step]}';

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                children: [
                  InkWell(
                    onTap: back,
                    borderRadius: BorderRadius.circular(25),
                    child: const CircleAvatar(
                      radius: 19,
                      backgroundColor: _ink,
                      child: Icon(
                        Icons.chevron_left,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                  children: [
                    Text(
                      pending
                          ? 'APPLICATION SUBMITTED'
                          : changes
                          ? 'APPLICATION UPDATE'
                          : stepLabel,
                      style: const TextStyle(
                        color: _clay,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    if (!pending && !changes)
                      const Divider(color: _line, height: 1),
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
              color: const Color(0xFFFFFCF7),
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
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      pending
                          ? 'Back to sign in'
                          : changes
                          ? 'Resubmit documents'
                          : step == lastStep
                          ? 'Submit for review'
                          : 'Continue',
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
      title,
      style: const TextStyle(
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
          label,
          style: const TextStyle(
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
          style: const TextStyle(fontSize: 13, color: _ink),
          validator: (value) => required && (value?.trim().isEmpty ?? true)
              ? 'Required field'
              : null,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 12, color: _muted),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: _line),
              borderRadius: BorderRadius.circular(11),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: _clay),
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
      text,
      style: const TextStyle(fontSize: 11, color: _muted, height: 1.4),
    ),
  );

  Widget _uploadBox(String label, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(11),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ),
          const Text(
            'Upload',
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
          color: Colors.white,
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
                    title,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    draft.documents[title]?.name ??
                        (required ? 'Required' : 'Optional'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 10),
                  ),
                ],
              ),
            ),
            Text(
              draft.documents.containsKey(title) ? 'Replace' : 'Upload',
              style: const TextStyle(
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
          backgroundColor: rejected ? const Color(0xFFF8DEDC) : _sand,
          child: Icon(
            rejected
                ? (guide ? Icons.close : Icons.priority_high)
                : Icons.schedule,
            size: 34,
            color: rejected ? const Color(0xFFC94D49) : _clay,
          ),
        ),
        const SizedBox(height: 25),
        Text(
          rejected
              ? (guide ? 'Application needs changes' : 'Documents need changes')
              : 'Pending admin approval',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _ink,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          rejected
              ? 'Please review the feedback and resubmit.'
              : (guide
                    ? 'We will notify you when your guide application is reviewed.'
                    : 'Your documents are being reviewed. We will notify you of the result.'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 12, height: 1.5),
        ),
        if (rejected) ...[
          const SizedBox(height: 30),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: _line),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ADMIN FEEDBACK',
                  style: TextStyle(
                    color: _clay,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  draft.adminFeedback,
                  style: const TextStyle(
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
