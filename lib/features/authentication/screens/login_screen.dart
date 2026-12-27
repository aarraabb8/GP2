import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'account_recovery_screen.dart';
import 'signup_screen.dart';
import 'auth_gate.dart';
import 'otp_verification_screen.dart';
import '../../../core/demo/demo_bar.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../auth_messages.dart';
import '../../../core/theme/js_palette.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static Color get bg => JsPalette.canvas;
  static Color get dark => JsPalette.text;
  static Color get accent => JsPalette.primary;
  static Color get muted => JsPalette.muted;
  static Color get border => JsPalette.border;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool showPassword = false;
  bool submitted = false;
  bool isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  bool get validEmail => RegExp(
    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
  ).hasMatch(emailController.text.trim());

  Future<void> login() async {
    if (isLoading) return;

    setState(() => submitted = true);

    if (!validEmail || passwordController.text.isEmpty) {
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      if (!mounted) return;

      if (response.session != null && response.user != null) {
        // AuthGate opens Home. The root navigator: a guest signs in from
        // inside a tab, and the app must not open inside that tab.
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthGate()),
          (route) => false,
        );
      } else {
        showMessage(context.tr('Unable to log in. Please try again.', 'تعذّر تسجيل الدخول. حاول مرة أخرى.'));
      }
    } on AuthException catch (error) {
      if (!mounted) return;

      final message = error.message.toLowerCase();

      if (message.contains('invalid login credentials')) {
        showMessage(context.tr('Incorrect email or password.', 'البريد الإلكتروني أو كلمة المرور غير صحيحة.'));
      } else if (message.contains('email not confirmed')) {
        showMessage(
          context.tr('Please verify your email before logging in.', 'يُرجى تأكيد بريدك الإلكتروني قبل تسجيل الدخول.'),
          action: SnackBarAction(label: context.tr('Enter code', 'أدخل الرمز'), onPressed: openVerification),
        );
      } else {
        showMessage(authErrorText(context, error));
      }
    } catch (_) {
      if (!mounted) return;

      showMessage(context.tr('Something went wrong. Check your connection and try again.', 'حدث خطأ. تحقّق من اتصالك بالإنترنت وحاول مرة أخرى.'));
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void showMessage(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), action: action));
  }

  // For someone who closed the app before entering the sign-up code.
  void openVerification() {
    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            OtpVerificationScreen(email: emailController.text.trim()),
      ),
    );
  }

  void openAccountRecovery() {
    if (isLoading) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AccountRecoveryScreen()),
    );
  }

  InputDecoration inputDecoration({
    required String hint,
    bool hasError = false,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 12, color: muted),
      filled: true,
      fillColor: JsPalette.surface,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: hasError ? accent : border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: dark, width: 1.4),
      ),
    );
  }

  Widget fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(label, style: TextStyle(color: muted, fontSize: 12)),
    );
  }

  Widget socialButton({
    required String label,
    required Widget icon,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: JsPalette.surface,
          foregroundColor: dark,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 10),
            // Flexible so long labels (e.g. context.tr("Demo login (no account)", 'دخول تجريبي (دون حساب)')) fit
            // narrow phones and large text sizes instead of overflowing.
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void showNotConnected(String message) {
    showMessage(message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: JsPalette.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: border),
                    ),
                    child: IconButton(
                      tooltip: context.tr('Back', 'رجوع'),
                      padding: EdgeInsets.zero,
                      icon: JsBackIcon(color: dark, size: 25),
                      onPressed: isLoading
                          ? null
                          : () => Navigator.maybePop(context),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      context.tr('Log in', 'تسجيل الدخول'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: dark,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 42),
                ],
              ),

              const SizedBox(height: 28),

              Text(
                context.tr('Welcome back', 'مرحبًا بعودتك'),
                style: TextStyle(
                  fontFamily: 'CormorantGaramond',
                  color: dark,
                  fontSize: 31,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 24),

              fieldLabel(context.tr('Email', 'البريد الإلكتروني')),
              SizedBox(
                height: 49,
                child: TextField(
                  controller: emailController,
                  enabled: !isLoading,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (submitted) setState(() {});
                  },
                  decoration: inputDecoration(
                    hint: 'name@example.com',
                    hasError: submitted && !validEmail,
                  ),
                ),
              ),

              if (submitted && !validEmail) ...[
                const SizedBox(height: 5),
                Text(
                  context.tr('Enter a valid email address', 'أدخل بريدًا إلكترونيًا صحيحًا'),
                  style: TextStyle(color: accent, fontSize: 11),
                ),
              ],

              const SizedBox(height: 18),

              fieldLabel(context.tr('Password', 'كلمة المرور')),
              SizedBox(
                height: 49,
                child: TextField(
                  controller: passwordController,
                  enabled: !isLoading,
                  obscureText: !showPassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => login(),
                  onChanged: (_) {
                    if (submitted) setState(() {});
                  },
                  decoration: inputDecoration(
                    hint: context.tr('Enter password', 'أدخل كلمة المرور'),
                    hasError: submitted && passwordController.text.isEmpty,
                    suffix: IconButton(
                      tooltip: showPassword ? context.tr('Hide password', 'إخفاء كلمة المرور') : context.tr('Show password', 'إظهار كلمة المرور'),
                      icon: Icon(
                        showPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: muted,
                        size: 19,
                      ),
                      onPressed: () {
                        setState(() {
                          showPassword = !showPassword;
                        });
                      },
                    ),
                  ),
                ),
              ),

              if (submitted && passwordController.text.isEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  context.tr('Password is required', 'كلمة المرور مطلوبة'),
                  style: TextStyle(color: accent, fontSize: 11),
                ),
              ],

              const SizedBox(height: 12),

              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: isLoading ? null : openAccountRecovery,
                  child: Text(
                    context.tr('Forgot password?', 'نسيت كلمة المرور؟'),
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 53,
                child: ElevatedButton(
                  onPressed: isLoading ? null : login,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: dark,
                    foregroundColor: JsPalette.onPrimary,
                    disabledBackgroundColor: dark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isLoading
                      ? SizedBox(
                          width: 21,
                          height: 21,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: JsPalette.surface,
                          ),
                        )
                      : Text(
                          context.tr('Log in', 'تسجيل الدخول'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 19),

              Row(
                children: [
                  Expanded(child: Divider(color: border)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      context.tr('or', 'أو'),
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
                  ),
                  Expanded(child: Divider(color: border)),
                ],
              ),

              const SizedBox(height: 19),

              socialButton(
                label: context.tr('Continue with Google', 'المتابعة باستخدام Google'),
                icon: const Text(
                  'G',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4285F4),
                  ),
                ),
                onPressed: () {
                  showNotConnected(context.tr('Google Sign-In is not connected yet.', 'تسجيل الدخول عبر Google غير متاح بعد.'));
                },
              ),

              const SizedBox(height: 12),

              socialButton(
                label: context.tr('Continue with Apple', 'المتابعة باستخدام Apple'),
                icon: Icon(Icons.apple, color: dark, size: 22),
                onPressed: () {
                  showNotConnected(context.tr('Apple Sign-In is not connected yet.', 'تسجيل الدخول عبر Apple غير متاح بعد.'));
                },
              ),

              // Local demo login - shown only in demo-enabled debug builds.
              // Never calls Supabase; see DemoMode.
              if (DemoMode.isEnabled) ...[
                const SizedBox(height: 12),
                socialButton(
                  label: context.tr('Demo login (no account)', 'دخول تجريبي (دون حساب)'),
                  icon: Icon(Icons.science_outlined, color: accent, size: 20),
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    final unavailable = context.tr('Demo is unavailable while signed in to a real account.', 'الوضع التجريبي غير متاح أثناء تسجيل الدخول بحساب حقيقي.');
                    final started = await startDemo(navigator);
                    if (!started) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            unavailable,
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],

              const SizedBox(height: 22),

              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    Text(
                      context.tr('New here? ', 'جديد هنا؟ '),
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                    GestureDetector(
                      onTap: isLoading
                          ? null
                          : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SignUpScreen(),
                                ),
                              );
                            },
                      child: Text(
                        context.tr('Sign up', 'إنشاء حساب'),
                        style: TextStyle(
                          color: accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
