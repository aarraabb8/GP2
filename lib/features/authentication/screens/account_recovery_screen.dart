import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../auth_messages.dart';
import '../../../core/theme/js_palette.dart';

// JordanSide A2 — Account Recovery (8 Figma states).
// Supabase Auth recovery flow. demoPage is only for Figma previews.
class AccountRecoveryScreen extends StatefulWidget {
  const AccountRecoveryScreen({super.key, this.demoPage = 1});

  // 1–8 selects the initial Figma frame for UI preview.
  final int demoPage;

  @override
  State<AccountRecoveryScreen> createState() => _AccountRecoveryScreenState();
}

enum _RecoveryStep {
  email,
  code,
  wrongCode,
  locked,
  newPassword,
  success,
  notFound,
  deactivated,
}

class _AccountRecoveryScreenState extends State<AccountRecoveryScreen> {
  static Color get _bg => JsPalette.canvas;
  static Color get _ink => JsPalette.text;
  static Color get _muted => JsPalette.muted;
  static Color get _line => JsPalette.borderStrong;
  static Color get _red => JsPalette.danger;
  static Color get _redBg => JsPalette.dangerBg;

  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _code = List.generate(6, (_) => TextEditingController());
  final _focus = List.generate(6, (_) => FocusNode());
  _RecoveryStep _step = _RecoveryStep.email;
  int _attempts = 0;
  bool _busy = false;
  bool _verified = false;
  DateTime? _resendAvailableAt;

  @override
  void initState() {
    super.initState();
    if (widget.demoPage >= 1 &&
        widget.demoPage <= _RecoveryStep.values.length) {
      _step = _RecoveryStep.values[widget.demoPage - 1];
    }
    if (_step == _RecoveryStep.wrongCode) _attempts = 1;
  }

  String? _passwordError;

  @override
  void dispose() {
    // Leaving before the new password is saved must not keep the user signed
    // in through the emailed code.
    if (_verified) _endRecoverySession();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    for (final controller in _code) {
      controller.dispose();
    }
    for (final node in _focus) {
      node.dispose();
    }
    super.dispose();
  }

  void _go(_RecoveryStep step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
  }

  void _back() {
    switch (_step) {
      case _RecoveryStep.email:
        Navigator.of(context).maybePop();
      case _RecoveryStep.code:
      case _RecoveryStep.wrongCode:
        _go(_RecoveryStep.email);
      case _RecoveryStep.newPassword:
        _message(context.tr('Finish updating your password to continue.', 'أكمل تحديث كلمة المرور للمتابعة.'));
      default:
        _go(_RecoveryStep.email);
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _sendCode({bool resend = false}) async {
    if (_busy) return;
    final value = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
      _message(context.tr('Please enter a valid email address', 'يُرجى إدخال بريد إلكتروني صحيح'));
      return;
    }
    if (_resendAvailableAt != null &&
        DateTime.now().isBefore(_resendAvailableAt!)) {
      _message(context.tr('Please wait before requesting another code.', 'يُرجى الانتظار قبل طلب رمز آخر.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(value);
      if (!mounted) return;
      for (final controller in _code) {
        controller.clear();
      }
      _attempts = 0;
      _verified = false;
      _resendAvailableAt = DateTime.now().add(const Duration(seconds: 60));
      _go(_RecoveryStep.code);
      _message(
        resend
            ? context.tr('If the address is registered, a new code has been sent.', 'إذا كان هذا البريد مسجّلًا، فقد أرسلنا رمزًا جديدًا.')
            : context.tr('If the address is registered, check your email for the code.', 'إذا كان هذا البريد مسجّلًا، فستجد الرمز في بريدك الإلكتروني.'),
      );
    } on AuthException catch (error) {
      _message(authErrorText(context, error));
    } catch (_) {
      _message(context.tr('Could not request a code. Check your connection.', 'تعذّر طلب الرمز. تحقّق من اتصالك بالإنترنت.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_busy || _attempts >= 3) return;
    final value = _code.map((e) => e.text).join();
    if (value.length != 6) {
      _message(context.tr('Enter the 6-digit code', 'أدخل الرمز المكوّن من 6 أرقام'));
      return;
    }
    setState(() => _busy = true);
    try {
      final response = await Supabase.instance.client.auth.verifyOTP(
        email: _email.text.trim(),
        token: value,
        type: OtpType.recovery,
      );
      if (!mounted) return;
      if (response.user == null ||
          Supabase.instance.client.auth.currentSession == null) {
        _message(context.tr('Verification did not complete. Please try again.', 'لم يكتمل التحقق. حاول مرة أخرى.'));
        return;
      }
      _verified = true;
      _go(_RecoveryStep.newPassword);
    } on AuthException catch (error) {
      if (!mounted) return;
      _attempts++;
      _go(_attempts >= 3 ? _RecoveryStep.locked : _RecoveryStep.wrongCode);
      _message(authErrorText(context, error));
    } catch (_) {
      _message(context.tr('Could not verify the code. Check your connection.', 'تعذّر التحقق من الرمز. تحقّق من اتصالك بالإنترنت.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _endRecoverySession() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {
      // The device is signed out first; only telling the server failed.
    }
  }

  Future<void> _updatePassword() async {
    if (_busy ||
        !_verified ||
        Supabase.instance.client.auth.currentSession == null) {
      _message(context.tr('Please verify your email code first.', 'يُرجى تأكيد الرمز المرسل إلى بريدك أولًا.'));
      return;
    }
    final password = _password.text;
    final valid =
        password.length >= 8 &&
        password.length <= 16 &&
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password) &&
        RegExp(r'\d').hasMatch(password) &&
        RegExp(r'[^A-Za-z0-9]').hasMatch(password);
    if (!valid || password != _confirm.text) {
      setState(
        () => _passwordError = !valid
            ? context.tr('Please meet all password requirements', 'يُرجى استيفاء جميع شروط كلمة المرور')
            : context.tr('Both passwords must match.', 'يجب أن تتطابق كلمتا المرور.'),
      );
      return;
    }
    setState(() {
      _passwordError = null;
      _busy = true;
    });
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: password),
      );
      if (!mounted) return;
      _verified = false;
      _password.clear();
      _confirm.clear();
      _go(_RecoveryStep.success);
      // Leave the recovery session before returning to the login screen.
      await _endRecoverySession();
    } on AuthException catch (error) {
      if (!mounted) return;
      _message(authErrorText(context, error));
    } catch (_) {
      if (!mounted) return;
      _message(context.tr('Could not update password. Please try again.', 'تعذّر تحديث كلمة المرور. حاول مرة أخرى.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showBottom = {
      _RecoveryStep.email,
      _RecoveryStep.code,
      _RecoveryStep.wrongCode,
      _RecoveryStep.newPassword,
    }.contains(_step);
    return PopScope(
      // System Back does what the header button does.
      canPop: _step == _RecoveryStep.email || _step == _RecoveryStep.success,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _content(),
              ),
            ),
            if (showBottom)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: _primary(
                  _busy ? context.tr('Please wait...', 'يُرجى الانتظار...') : _bottomLabel(),
                  _bottomAction,
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _header() {
    final title = switch (_step) {
      _RecoveryStep.email => context.tr('Forgot password', 'نسيت كلمة المرور'),
      _RecoveryStep.code || _RecoveryStep.wrongCode => context.tr('Check your email', 'تحقّق من بريدك الإلكتروني'),
      _RecoveryStep.locked => context.tr('Verification', 'التحقق'),
      _RecoveryStep.newPassword => context.tr('New password', 'كلمة المرور الجديدة'),
      _RecoveryStep.success => '',
      _RecoveryStep.notFound || _RecoveryStep.deactivated => context.tr('Log in', 'تسجيل الدخول'),
    };
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
          if (_step != _RecoveryStep.success)
            PositionedDirectional(
              start: 20,
              child: InkWell(
                onTap: _back,
                borderRadius: BorderRadius.circular(50),
                child: Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: JsPalette.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: _line),
                  ),
                  child: JsBackIcon(size: 22, color: _ink),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _content() {
    switch (_step) {
      case _RecoveryStep.email:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 3),
            _heading(context.tr('Reset your password', 'إعادة تعيين كلمة المرور')),
            const SizedBox(height: 13),
            _hint(context.tr("We'll email you a code", 'سنرسل لك رمزًا عبر البريد الإلكتروني')),
            const SizedBox(height: 12),
            _fieldLabel(context.tr('Email', 'البريد الإلكتروني')),
            const SizedBox(height: 6),
            _input(_email, hint: context.tr('Email', 'البريد الإلكتروني'), keyboard: TextInputType.emailAddress),
          ],
        );
      case _RecoveryStep.code:
      case _RecoveryStep.wrongCode:
        final wrong = _step == _RecoveryStep.wrongCode;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 3),
            _heading(context.tr('Enter the code', 'أدخل الرمز')),
            const SizedBox(height: 13),
            if (!wrong) _hint(context.tr('Sent to ${_email.text.trim()}', 'أُرسل إلى ${_email.text.trim()}')),
            if (wrong) ...[
              const SizedBox(height: 5),
              _alert(context.tr('Wrong code - ${3 - _attempts} tries left', 'رمز غير صحيح - تبقّت ${3 - _attempts} محاولات')),
            ],
            const SizedBox(height: 14),
            _otp(wrong),
            const SizedBox(height: 13),
            GestureDetector(
              onTap: _busy ? null : () => _sendCode(resend: true),
              child: Text(
                context.tr('Resend code', 'إعادة إرسال الرمز'),
                style: TextStyle(color: _red, fontSize: 13),
              ),
            ),
          ],
        );
      case _RecoveryStep.locked:
        return Column(
          children: [
            const SizedBox(height: 0),
            _alert(context.tr('Too many tries - session locked', 'محاولات كثيرة - تم قفل الجلسة')),
            const SizedBox(height: 40),
            _roundIcon(Icons.lock_outline),
            const SizedBox(height: 15),
            _centerTitle(context.tr('Try again later', 'حاول لاحقًا')),
            const SizedBox(height: 13),
            _hint(
              context.tr('Too many attempts in this session. Try requesting a new code later.', 'محاولات كثيرة في هذه الجلسة. اطلب رمزًا جديدًا لاحقًا.'),
              centered: true,
            ),
            const SizedBox(height: 37),
            _secondary(
              context.tr('Back to log in', 'العودة إلى تسجيل الدخول'),
              () => Navigator.of(context).maybePop(),
            ),
          ],
        );
      case _RecoveryStep.newPassword:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            _fieldLabel(context.tr('New password', 'كلمة المرور الجديدة')),
            const SizedBox(height: 6),
            _input(
              _password,
              hint: context.tr('New password', 'كلمة المرور الجديدة'),
              obscure: true,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 15),
            _fieldLabel(context.tr('Confirm new password', 'تأكيد كلمة المرور الجديدة')),
            const SizedBox(height: 6),
            _input(
              _confirm,
              hint: context.tr('Confirm new password', 'تأكيد كلمة المرور الجديدة'),
              obscure: true,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 11),
            _hint(context.tr('Both passwords must match.', 'يجب أن تتطابق كلمتا المرور.')),
            if (_passwordError != null) ...[
              const SizedBox(height: 8),
              Text(
                _passwordError!,
                style: TextStyle(color: _red, fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              context.tr('Suggest a strong password', 'اقترح كلمة مرور قوية'),
              style: TextStyle(
                color: _red,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: JsPalette.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _requirement(
                    context.tr('8–16 characters', 'من 8 إلى 16 حرفًا'),
                    _password.text.length >= 8 && _password.text.length <= 16,
                  ),
                  _requirement(
                    context.tr('Uppercase letter', 'حرف كبير'),
                    RegExp(r'[A-Z]').hasMatch(_password.text),
                  ),
                  _requirement(
                    context.tr('Lowercase letter', 'حرف صغير'),
                    RegExp(r'[a-z]').hasMatch(_password.text),
                  ),
                  _requirement(
                    context.tr('Number', 'رقم'),
                    RegExp(r'\d').hasMatch(_password.text),
                  ),
                  _requirement(
                    context.tr('Special character', 'رمز خاص'),
                    RegExp(r'[^A-Za-z0-9]').hasMatch(_password.text),
                  ),
                ],
              ),
            ),
          ],
        );
      case _RecoveryStep.success:
        return Column(
          children: [
            const SizedBox(height: 23),
            _roundIcon(Icons.check, success: true),
            const SizedBox(height: 16),
            _centerTitle(context.tr('Password updated', 'تم تحديث كلمة المرور')),
            const SizedBox(height: 13),
            _hint(context.tr('Log in with your new password', 'سجّل الدخول بكلمة المرور الجديدة'), centered: true),
            const SizedBox(height: 30),
            _primary(context.tr('Log in', 'تسجيل الدخول'), () => Navigator.of(context).maybePop()),
          ],
        );
      case _RecoveryStep.notFound:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            _fieldLabel(context.tr('Email', 'البريد الإلكتروني')),
            const SizedBox(height: 6),
            _input(
              _email,
              hint: context.tr('Email', 'البريد الإلكتروني'),
              keyboard: TextInputType.emailAddress,
              error: true,
            ),
            const SizedBox(height: 7),
            Text(
              context.tr('No account found', 'لا يوجد حساب بهذا البريد'),
              style: TextStyle(color: _red, fontSize: 12),
            ),
            const SizedBox(height: 18),
            _primary(
              context.tr('Create account', 'إنشاء حساب'),
              () => _demoMessage(context.tr('Connect to your sign-up screen', 'انتقل إلى صفحة إنشاء الحساب')),
            ),
            const SizedBox(height: 12),
            _secondary(context.tr('Try another email', 'جرّب بريدًا آخر'), () => _go(_RecoveryStep.email)),
          ],
        );
      case _RecoveryStep.deactivated:
        return Column(
          children: [
            _alert(context.tr('Account deactivated', 'الحساب معطّل')),
            const SizedBox(height: 40),
            _roundIcon(Icons.person_outline),
            const SizedBox(height: 16),
            _centerTitle(context.tr('Contact support', 'تواصل مع الدعم')),
            const SizedBox(height: 12),
            _hint(context.tr('Your account is deactivated', 'حسابك معطّل'), centered: true),
            const SizedBox(height: 35),
            _primary(
              context.tr('Contact support', 'تواصل مع الدعم'),
              () => _demoMessage(context.tr('Connect to your support channel', 'تواصل مع فريق الدعم')),
            ),
          ],
        );
    }
  }

  Widget _otp(bool wrong) => Row(
    children: List.generate(6, (index) {
      return Expanded(
        child: Padding(
          padding: EdgeInsets.only(right: index == 5 ? 0 : 8),
          child: SizedBox(
            height: 56,
            child: TextField(
              controller: _code[index],
              focusNode: _focus[index],
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 1,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: TextStyle(
                color: _ink,
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
              decoration: InputDecoration(
                counterText: '',
                contentPadding: EdgeInsets.zero,
                filled: true,
                fillColor: wrong ? _redBg : JsPalette.surface,
                enabledBorder: _otpBorder(wrong ? _red : _line),
                focusedBorder: _otpBorder(_ink),
              ),
              onChanged: (value) {
                if (value.isNotEmpty && index < 5) {
                  _focus[index + 1].requestFocus();
                } else if (value.isEmpty && index > 0) {
                  _focus[index - 1].requestFocus();
                }
              },
            ),
          ),
        ),
      );
    }),
  );

  OutlineInputBorder _otpBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: color),
  );

  Widget _input(
    TextEditingController controller, {
    required String hint,
    bool obscure = false,
    bool error = false,
    TextInputType? keyboard,
    ValueChanged<String>? onChanged,
  }) => SizedBox(
    height: 52,
    child: TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      onChanged: onChanged,
      style: TextStyle(color: _ink, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: _muted),
        filled: true,
        fillColor: JsPalette.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: error ? _red : _ink),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: _ink, width: 1.5),
        ),
      ),
    ),
  );

  Widget _heading(String text) => Text(
    text,
    style: TextStyle(
      fontFamily: 'CormorantGaramond',
      fontSize: 30,
      fontWeight: FontWeight.w600,
      height: 1.12,
      color: _ink,
    ),
  );
  Widget _centerTitle(String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontFamily: 'CormorantGaramond',
      fontSize: 23,
      fontWeight: FontWeight.w600,
      color: _ink,
    ),
  );
  Widget _hint(String text, {bool centered = false}) => Text(
    text,
    textAlign: centered ? TextAlign.center : TextAlign.start,
    style: TextStyle(color: _muted, fontSize: 13),
  );
  Widget _fieldLabel(String text) =>
      Text(text, style: TextStyle(color: _muted, fontSize: 12));

  Widget _alert(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    decoration: BoxDecoration(
      color: _redBg,
      border: Border.all(color: _red),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        Icon(Icons.warning_amber_outlined, color: _red, size: 19),
        const SizedBox(width: 9),
        Expanded(
          child: Text(text, style: TextStyle(color: _ink, fontSize: 12)),
        ),
      ],
    ),
  );

  Widget _roundIcon(IconData icon, {bool success = false}) => Container(
    width: 76,
    height: 76,
    decoration: BoxDecoration(
      color: success ? JsPalette.oliveTint : JsPalette.surfaceAlt,
      shape: BoxShape.circle,
    ),
    child: Icon(
      icon,
      color: success ? JsPalette.success : _red,
      size: 28,
    ),
  );

  Widget _requirement(String label, bool valid) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(
          valid ? Icons.check : Icons.close,
          color: valid ? JsPalette.success : _red,
          size: 16,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: TextStyle(color: _ink, fontSize: 12))),
      ],
    ),
  );

  Widget _primary(String label, VoidCallback action) => SizedBox(
    width: double.infinity,
    height: 52,
    child: ElevatedButton(
      onPressed: _busy ? null : action,
      style: ElevatedButton.styleFrom(
        backgroundColor: _ink,
        foregroundColor: JsPalette.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
  );

  Widget _secondary(String label, VoidCallback action) => SizedBox(
    width: double.infinity,
    height: 52,
    child: OutlinedButton(
      onPressed: action,
      style: OutlinedButton.styleFrom(
        foregroundColor: _ink,
        side: BorderSide(color: _line),
        backgroundColor: JsPalette.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
  );

  String _bottomLabel() => switch (_step) {
    _RecoveryStep.email => context.tr('Send code', 'إرسال الرمز'),
    _RecoveryStep.code || _RecoveryStep.wrongCode => context.tr('Verify', 'تحقّق'),
    _RecoveryStep.newPassword => context.tr('Update password', 'تحديث كلمة المرور'),
    _ => '',
  };

  void _bottomAction() {
    if (_busy) return;
    switch (_step) {
      case _RecoveryStep.email:
        _sendCode();
      case _RecoveryStep.code:
      case _RecoveryStep.wrongCode:
        _verify();
      case _RecoveryStep.newPassword:
        _updatePassword();
      default:
        break;
    }
  }

  void _demoMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
