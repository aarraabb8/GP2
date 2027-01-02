import 'dart:math';

import 'package:flutter/material.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'otp_verification_screen.dart';
import 'login_screen.dart';
import 'google_auth_button.dart';
import 'interests_screen.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../auth_messages.dart';
import '../../../core/theme/js_palette.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  static Color get background => JsPalette.canvas;
  static Color get dark => JsPalette.text;
  static Color get accent => JsPalette.primary;
  static Color get borderColor => JsPalette.border;
  static Color get muted => JsPalette.muted;
  static Color get buttonDisabled => JsPalette.surfaceAlt;

  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  String selectedCountryCode = '+962';

  bool showPassword = false;
  bool showConfirmPassword = false;
  bool savePassword = false;
  bool submitted = false;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();

    for (final controller in [
      firstName,
      lastName,
      email,
      phone,
      password,
      confirmPassword,
    ]) {
      controller.addListener(_refresh);
    }
  }

  void _refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    firstName.dispose();
    lastName.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  // Email validation
  bool get validEmail {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.text.trim());
  }

  // Phone validation
  bool get validPhone {
    final number = phone.text.trim().replaceAll(RegExp(r'[\s()-]'), '');

    return RegExp(r'^\d{6,15}$').hasMatch(number);
  }

  String get fullPhoneNumber {
    final number = phone.text.trim().replaceAll(RegExp(r'[\s()-]'), '');

    final normalized = number.replaceFirst(RegExp(r'^0+'), '');

    return '$selectedCountryCode$normalized';
  }

  // Password validation
  bool get passwordLength =>
      password.text.length >= 8 && password.text.length <= 16;

  bool get passwordCase =>
      RegExp(r'[A-Z]').hasMatch(password.text) &&
      RegExp(r'[a-z]').hasMatch(password.text);

  bool get passwordNumber => RegExp(r'[0-9]').hasMatch(password.text);

  bool get passwordSymbol => RegExp(r'[^A-Za-z0-9]').hasMatch(password.text);

  bool get validPassword =>
      passwordLength && passwordCase && passwordNumber && passwordSymbol;

  // Confirm password validation
  bool get passwordsMatch =>
      confirmPassword.text.isNotEmpty && password.text == confirmPassword.text;

  bool get canContinue =>
      firstName.text.trim().isNotEmpty &&
      lastName.text.trim().isNotEmpty &&
      validEmail &&
      validPhone &&
      validPassword &&
      passwordsMatch;

  // Suggest strong password
  void suggestPassword() {
    final random = Random.secure();

    const upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    const lower = 'abcdefghijkmnopqrstuvwxyz';
    const digits = '23456789';
    const symbols = '!@#%&*?';
    const all = upper + lower + digits + symbols;

    final chars = <String>[
      upper[random.nextInt(upper.length)],
      lower[random.nextInt(lower.length)],
      digits[random.nextInt(digits.length)],
      symbols[random.nextInt(symbols.length)],
      ...List.generate(10, (_) => all[random.nextInt(all.length)]),
    ]..shuffle(random);

    final suggested = chars.join();

    password.text = suggested;
    confirmPassword.text = suggested;
  }

  // Sign up with Supabase
  Future<void> continueSignup() async {
    if (isLoading) return;

    setState(() {
      submitted = true;
    });

    if (!canContinue) return;

    setState(() {
      isLoading = true;
    });

    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: email.text.trim(),
        password: password.text,
        data: {
          'first_name': firstName.text.trim(),
          'last_name': lastName.text.trim(),
          'phone': fullPhoneNumber,
        },
      );

      if (!mounted) return;

      if (response.session != null) {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const InterestsScreen()),
          (route) => route.isFirst,
        );
      } else if (response.user?.identities?.isEmpty ?? false) {
        // Supabase answers like this for an address that already has an
        // account. It sends no code, so the code screen would be a dead end.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr(
                'This email already has an account. Please log in.',
                'هذا البريد الإلكتروني مسجّل مسبقًا. يُرجى تسجيل الدخول.',
              ),
            ),
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpVerificationScreen(email: email.text.trim()),
          ),
        );
      }
    } on AuthException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(authErrorText(context, error))));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Could not sign up. Please try again.',
              'تعذّر إنشاء الحساب. حاول مرة أخرى.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Widget fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: TextStyle(
          color: muted,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget inputField({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    bool isPassword = false,
    bool passwordVisible = false,
    bool error = false,
    Widget? suffix,
  }) {
    return SizedBox(
      height: 46,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: isPassword && !passwordVisible,
        autocorrect: false,
        enableSuggestions: !isPassword,
        style: TextStyle(color: dark, fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: JsPalette.disabledText, fontSize: 12),
          filled: true,
          fillColor: JsPalette.surface,
          suffixIcon: suffix,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: BorderSide(
              color: error ? accent : borderColor,
              width: error ? 1.4 : 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: BorderSide(color: error ? accent : dark, width: 1.3),
          ),
        ),
      ),
    );
  }

  Widget passwordRule(String label, bool passed) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Icon(
            passed ? Icons.check : Icons.close,
            color: passed ? const Color(0xFF839879) : accent,
            size: 15,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 11, color: passed ? muted : accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget countryCodeField() {
    return Container(
      height: 46,
      width: 105,
      decoration: BoxDecoration(
        color: JsPalette.surface,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: borderColor),
      ),
      child: CountryCodePicker(
        onChanged: (country) {
          setState(() {
            selectedCountryCode = country.dialCode ?? '+962';
          });
        },
        initialSelection: 'JO',
        favorite: const ['JO', 'SA', 'AE', 'PS'],
        showFlag: false,
        showFlagDialog: false,
        showCountryOnly: false,
        showOnlyCountryWhenClosed: false,
        showDropDownButton: true,
        alignLeft: false,
        padding: EdgeInsets.zero,
        textStyle: TextStyle(color: dark, fontSize: 12),
        dialogTextStyle: TextStyle(color: dark),
        searchStyle: TextStyle(color: dark),
        dialogBackgroundColor: background,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final emailError = submitted && !validEmail;
    final phoneError = submitted && !validPhone;

    final confirmError =
        (submitted || confirmPassword.text.isNotEmpty) && !passwordsMatch;

    return Scaffold(
      backgroundColor: background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: JsPalette.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: borderColor),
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
                      context.tr('Sign up', 'إنشاء حساب'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: dark,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  SizedBox(
                    width: 42,
                    child: Text(
                      context.tr('1 of 3', '1 من 3'),
                      textAlign: TextAlign.right,
                      style: TextStyle(color: accent, fontSize: 11),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              // Title
              Text(
                context.tr('Create account', 'أنشئ حسابك'),
                style: TextStyle(
                  fontFamily: 'CormorantGaramond',
                  color: dark,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.1,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                context.tr(
                  'Start your journey through Jordan.',
                  'ابدأ رحلتك في ربوع الأردن.',
                ),
                style: TextStyle(color: muted, fontSize: 12),
              ),

              const SizedBox(height: 27),

              // First and Last Name
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fieldLabel(context.tr('First name', 'الاسم الأول')),
                        inputField(
                          controller: firstName,
                          hint: context.tr('First name', 'الاسم الأول'),
                          error: submitted && firstName.text.trim().isEmpty,
                        ),
                        if (submitted && firstName.text.trim().isEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            context.tr('Enter your first name', 'اكتب اسمك الأول'),
                            style: TextStyle(color: accent, fontSize: 11),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fieldLabel(context.tr('Last name', 'اسم العائلة')),
                        inputField(
                          controller: lastName,
                          hint: context.tr('Last name', 'اسم العائلة'),
                          error: submitted && lastName.text.trim().isEmpty,
                        ),
                        if (submitted && lastName.text.trim().isEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            context.tr('Enter your last name', 'اكتب اسم العائلة'),
                            style: TextStyle(color: accent, fontSize: 11),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Email
              fieldLabel(context.tr('Email address', 'البريد الإلكتروني')),

              inputField(
                controller: email,
                hint: 'name@example.com',
                keyboardType: TextInputType.emailAddress,
                error: emailError,
              ),

              if (emailError) ...[
                const SizedBox(height: 5),
                Text(
                  context.tr(
                    'Enter a valid email address',
                    'أدخل بريدًا إلكترونيًا صحيحًا',
                  ),
                  style: TextStyle(color: accent, fontSize: 11),
                ),
              ],

              const SizedBox(height: 18),

              // Phone Number
              fieldLabel(context.tr('Phone number', 'رقم الهاتف')),

              Row(
                children: [
                  countryCodeField(),

                  const SizedBox(width: 10),

                  Expanded(
                    child: inputField(
                      controller: phone,
                      hint: context.tr('Phone number', 'رقم الهاتف'),
                      keyboardType: TextInputType.phone,
                      error: phoneError,
                    ),
                  ),
                ],
              ),

              if (phoneError) ...[
                const SizedBox(height: 5),
                Text(
                  context.tr(
                    'Enter a valid phone number',
                    'أدخل رقم هاتف صحيحًا',
                  ),
                  style: TextStyle(color: accent, fontSize: 11),
                ),
              ],

              const SizedBox(height: 18),

              // Password
              fieldLabel(context.tr('Password', 'كلمة المرور')),

              inputField(
                controller: password,
                hint: context.tr('Enter password', 'أدخل كلمة المرور'),
                isPassword: true,
                passwordVisible: showPassword,
                error: submitted && !validPassword,
                suffix: IconButton(
                  tooltip: showPassword
                      ? context.tr('Hide password', 'إخفاء كلمة المرور')
                      : context.tr('Show password', 'إظهار كلمة المرور'),
                  onPressed: () {
                    setState(() {
                      showPassword = !showPassword;
                    });
                  },
                  icon: Icon(
                    showPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: JsPalette.accentText,
                    size: 20,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Confirm Password
              fieldLabel(context.tr('Confirm password', 'تأكيد كلمة المرور')),

              inputField(
                controller: confirmPassword,
                hint: context.tr('Confirm password', 'تأكيد كلمة المرور'),
                isPassword: true,
                passwordVisible: showConfirmPassword,
                error: confirmError,
                suffix: IconButton(
                  tooltip: showConfirmPassword
                      ? context.tr('Hide password', 'إخفاء كلمة المرور')
                      : context.tr('Show password', 'إظهار كلمة المرور'),
                  onPressed: () {
                    setState(() {
                      showConfirmPassword = !showConfirmPassword;
                    });
                  },
                  icon: Icon(
                    showConfirmPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: JsPalette.accentText,
                    size: 20,
                  ),
                ),
              ),

              if (confirmError) ...[
                const SizedBox(height: 5),
                Text(
                  confirmPassword.text.isEmpty
                      ? context.tr('Confirm your password', 'أكّد كلمة المرور')
                      : context.tr(
                          'Passwords do not match',
                          'كلمتا المرور غير متطابقتين',
                        ),
                  style: TextStyle(color: accent, fontSize: 11),
                ),
              ],

              const SizedBox(height: 10),

              // Password Requirements
              if (password.text.isEmpty && !submitted)
                Text(
                  context.tr(
                    '8–16 characters, uppercase, lowercase, number & symbol',
                    'من 8 إلى 16 حرفًا: أحرف كبيرة وصغيرة ورقم ورمز',
                  ),
                  style: TextStyle(color: muted, fontSize: 10),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    passwordRule(
                      context.tr('8–16 characters', 'من 8 إلى 16 حرفًا'),
                      passwordLength,
                    ),
                    passwordRule(
                      context.tr('Uppercase & lowercase', 'أحرف كبيرة وصغيرة'),
                      passwordCase,
                    ),
                    passwordRule(
                      context.tr('A number', 'رقم واحد على الأقل'),
                      passwordNumber,
                    ),
                    passwordRule(
                      context.tr(
                        'A special character',
                        'رمز خاص واحد على الأقل',
                      ),
                      passwordSymbol,
                    ),
                  ],
                ),

              const SizedBox(height: 17),

              // Suggest Strong Password
              InkWell(
                onTap: isLoading ? null : suggestPassword,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(
                          'Suggest strong password',
                          'اقترح كلمة مرور قوية',
                        ),
                        style: TextStyle(
                          color: accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(Icons.refresh, color: accent, size: 23),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Save Password
              Row(
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: savePassword,
                      activeColor: accent,
                      side: const BorderSide(color: Color(0xFFB99B82)),
                      onChanged: (value) {
                        setState(() {
                          savePassword = value ?? false;
                        });
                      },
                    ),
                  ),

                  const SizedBox(width: 9),

                  Text(
                    context.tr('Save password', 'احفظ كلمة المرور'),
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),

              const SizedBox(height: 27),

              // Continue Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : continueSignup,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: canContinue && !isLoading
                        ? dark
                        : buttonDisabled,
                    foregroundColor: canContinue && !isLoading
                        ? JsPalette.surface
                        : JsPalette.muted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: isLoading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: dark,
                          ),
                        )
                      : Text(
                          context.tr('Continue', 'متابعة'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 19),

              Row(
                children: [
                  Expanded(child: Divider(color: borderColor)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      context.tr('or', 'أو'),
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
                  ),
                  Expanded(child: Divider(color: borderColor)),
                ],
              ),

              const SizedBox(height: 19),

              GoogleAuthButton(disabled: isLoading),

              const SizedBox(height: 25),

              // Login Link
              Center(
                child: Column(
                  children: [
                    Text(
                      context.tr(
                        'Already have an account?',
                        'لديك حساب بالفعل؟',
                      ),
                      style: TextStyle(color: dark, fontSize: 11),
                    ),

                    TextButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const LoginScreen(),
                                ),
                              );
                            },
                      child: Text(
                        context.tr('Log in', 'تسجيل الدخول'),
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
