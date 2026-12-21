import 'dart:math';

import 'package:flutter/material.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'otp_verification_screen.dart';
import 'login_screen.dart';
import 'interests_screen.dart';
import '../../../core/widgets/js_back_button.dart';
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
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const InterestsScreen()),
        );
      } else if (response.user?.identities?.isEmpty ?? false) {
        // Supabase answers like this for an address that already has an
        // account. It sends no code, so the code screen would be a dead end.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This email already has an account. Please log in.'),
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
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign up. Please try again.')),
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
          Text(
            label,
            style: TextStyle(fontSize: 11, color: passed ? muted : accent),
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
                      tooltip: 'Back',
                      padding: EdgeInsets.zero,
                      icon: JsBackIcon(color: dark, size: 25),
                      onPressed: isLoading
                          ? null
                          : () => Navigator.maybePop(context),
                    ),
                  ),

                  Expanded(
                    child: Text(
                      'Sign up',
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
                      '1 of 3',
                      textAlign: TextAlign.right,
                      style: TextStyle(color: accent, fontSize: 11),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              // Title
              Text(
                'Create account',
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
                'Start your journey through Jordan.',
                style: TextStyle(color: muted, fontSize: 12),
              ),

              const SizedBox(height: 27),

              // First and Last Name
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fieldLabel('First name'),
                        inputField(
                          controller: firstName,
                          hint: 'First name',
                          error: submitted && firstName.text.trim().isEmpty,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fieldLabel('Last name'),
                        inputField(
                          controller: lastName,
                          hint: 'Last name',
                          error: submitted && lastName.text.trim().isEmpty,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Email
              fieldLabel('Email address'),

              inputField(
                controller: email,
                hint: 'name@example.com',
                keyboardType: TextInputType.emailAddress,
                error: emailError,
              ),

              if (emailError) ...[
                const SizedBox(height: 5),
                Text(
                  'Enter a valid email address',
                  style: TextStyle(color: accent, fontSize: 11),
                ),
              ],

              const SizedBox(height: 18),

              // Phone Number
              fieldLabel('Phone number'),

              Row(
                children: [
                  countryCodeField(),

                  const SizedBox(width: 10),

                  Expanded(
                    child: inputField(
                      controller: phone,
                      hint: 'Phone number',
                      keyboardType: TextInputType.phone,
                      error: phoneError,
                    ),
                  ),
                ],
              ),

              if (phoneError) ...[
                const SizedBox(height: 5),
                Text(
                  'Enter a valid phone number',
                  style: TextStyle(color: accent, fontSize: 11),
                ),
              ],

              const SizedBox(height: 18),

              // Password
              fieldLabel('Password'),

              inputField(
                controller: password,
                hint: 'Enter password',
                isPassword: true,
                passwordVisible: showPassword,
                error: submitted && !validPassword,
                suffix: IconButton(
                  tooltip: showPassword ? 'Hide password' : 'Show password',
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
              fieldLabel('Confirm password'),

              inputField(
                controller: confirmPassword,
                hint: 'Confirm password',
                isPassword: true,
                passwordVisible: showConfirmPassword,
                error: confirmError,
                suffix: IconButton(
                  tooltip: showConfirmPassword ? 'Hide password' : 'Show password',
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
                      ? 'Confirm your password'
                      : 'Passwords do not match',
                  style: TextStyle(color: accent, fontSize: 11),
                ),
              ],

              const SizedBox(height: 10),

              // Password Requirements
              if (password.text.isEmpty && !submitted)
                Text(
                  '8–16 characters, uppercase, lowercase, '
                  'number & symbol',
                  style: TextStyle(color: muted, fontSize: 10),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    passwordRule('8–16 characters', passwordLength),
                    passwordRule('Uppercase & lowercase', passwordCase),
                    passwordRule('A number', passwordNumber),
                    passwordRule('A special character', passwordSymbol),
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
                        'Suggest strong password',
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
                    'Save password',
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
                      : const Text(
                          'Continue',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 25),

              // Login Link
              Center(
                child: Column(
                  children: [
                    Text(
                      'Already have an account?',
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
                        'Log in',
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
