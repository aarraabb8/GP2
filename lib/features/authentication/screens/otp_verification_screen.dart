import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'interests_screen.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../auth_messages.dart';
import '../../../core/theme/js_palette.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;

  const OtpVerificationScreen({super.key, required this.email});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  static Color get background => JsPalette.canvas;
  static Color get dark => JsPalette.text;
  static Color get accent => JsPalette.primary;
  static Color get muted => JsPalette.muted;
  static Color get borderColor => JsPalette.border;

  final List<TextEditingController> controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );

  final List<FocusNode> focusNodes = List.generate(6, (_) => FocusNode());

  Timer? timer;
  int secondsRemaining = 60;

  bool showError = false;
  bool isVerifying = false;
  bool isResending = false;

  /// Null shows the default "complete code" message in the current language.
  String? errorMessage;

  String get otpCode => controllers.map((controller) => controller.text).join();

  bool get isComplete => otpCode.length == 6;

  @override
  void initState() {
    super.initState();
    startTimer();
  }

  void startTimer() {
    timer?.cancel();

    setState(() {
      secondsRemaining = 60;
    });

    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (secondsRemaining > 0) {
        setState(() {
          secondsRemaining--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  // Resend verification code using Supabase
  Future<void> resendCode() async {
    if (secondsRemaining > 0 || isResending || isVerifying) {
      return;
    }

    setState(() {
      isResending = true;
      showError = false;
    });

    try {
      await Supabase.instance.client.auth.resend(
        type: OtpType.signup,
        email: widget.email.trim(),
      );

      if (!mounted) return;

      for (final controller in controllers) {
        controller.clear();
      }

      startTimer();
      focusNodes.first.requestFocus();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('A new verification code has been sent.', 'أرسلنا رمز تحقق جديدًا.'))),
      );
    } on AuthException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(authErrorText(context, error))));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('Could not resend the code. Please try again.', 'تعذّرت إعادة إرسال الرمز. حاول مرة أخرى.')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isResending = false;
        });
      }
    }
  }

  // Verify OTP using Supabase
  Future<void> verifyCode() async {
    if (isVerifying || isResending) return;

    if (!isComplete) {
      setState(() {
        showError = true;
        errorMessage = context.tr('Please enter the complete 6-digit code.', 'يُرجى إدخال الرمز كاملًا (6 أرقام).');
      });
      return;
    }

    setState(() {
      isVerifying = true;
      showError = false;
    });

    try {
      final response = await Supabase.instance.client.auth.verifyOTP(
        email: widget.email.trim(),
        token: otpCode,
        type: OtpType.signup,
      );

      if (!mounted) return;

      if (response.session != null) {
        timer?.cancel();

        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const InterestsScreen()),
          (route) => false,
        );
      } else {
        setState(() {
          showError = true;
          errorMessage = context.tr('Verification did not create a session. Please try again.',
              'لم يكتمل التحقق. حاول مرة أخرى.');
        });
      }
    } on AuthException catch (error) {
      if (!mounted) return;

      setState(() {
        showError = true;
        errorMessage = authErrorText(context, error);
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        showError = true;
        errorMessage = context.tr('Verification failed. Please try again.', 'فشل التحقق. حاول مرة أخرى.');
      });
    } finally {
      if (mounted) {
        setState(() {
          isVerifying = false;
        });
      }
    }
  }

  Widget otpField(int index) {
    return SizedBox(
      width: 48,
      height: 58,
      child: TextField(
        controller: controllers[index],
        focusNode: focusNodes[index],
        enabled: !isVerifying && !isResending,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w600,
          color: dark,
        ),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: JsPalette.surface,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: showError ? accent : borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: accent, width: 1.7),
          ),
        ),
        onChanged: (value) {
          setState(() {
            showError = false;
          });

          if (value.isNotEmpty && index < 5) {
            focusNodes[index + 1].requestFocus();
          } else if (value.isEmpty && index > 0) {
            focusNodes[index - 1].requestFocus();
          } else if (value.isNotEmpty && index == 5) {
            focusNodes[index].unfocus();
          }
        },
      ),
    );
  }

  @override
  void dispose() {
    timer?.cancel();

    for (final controller in controllers) {
      controller.dispose();
    }

    for (final node in focusNodes) {
      node.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 30),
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
                      padding: EdgeInsets.zero,
                      onPressed: isVerifying || isResending
                          ? null
                          : () => Navigator.maybePop(context),
                      tooltip: context.tr('Back', 'رجوع'),
                      icon: JsBackIcon(color: dark, size: 25),
                    ),
                  ),

                  Expanded(
                    child: Text(
                      context.tr('Verification', 'التحقق'),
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
                      context.tr('2 of 3', '2 من 3'),
                      textAlign: TextAlign.right,
                      style: TextStyle(color: accent, fontSize: 11),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 72),

              // Email icon
              Center(
                child: Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    color: JsPalette.surfaceAlt,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.mark_email_unread_outlined,
                    color: accent,
                    size: 38,
                  ),
                ),
              ),

              const SizedBox(height: 30),

              Center(
                child: Text(
                  context.tr('Check your email', 'تحقّق من بريدك الإلكتروني'),
                  style: TextStyle(
                    fontFamily: 'CormorantGaramond',
                    color: dark,
                    fontSize: 31,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Center(
                child: Text(
                  context.tr('We sent a 6-digit verification code to', 'أرسلنا رمز تحقق مكوّنًا من 6 أرقام إلى'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 13),
                ),
              ),

              const SizedBox(height: 5),

              Center(
                child: Text(
                  widget.email,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 45),

              Text(
                context.tr('Verification code', 'رمز التحقق'),
                style: TextStyle(
                  color: dark,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 13),

              // Six OTP fields
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 6; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Flexible(child: otpField(i)),
                  ],
                ],
              ),

              if (showError) ...[
                const SizedBox(height: 12),
                Text(
                  errorMessage ?? context.tr('Please enter the complete 6-digit code.', 'يُرجى إدخال الرمز كاملًا (6 أرقام).'),
                  style: TextStyle(color: accent, fontSize: 12),
                ),
              ],

              const SizedBox(height: 28),

              // Resend code
              Center(
                child: Column(
                  children: [
                    Text(
                      context.tr("Didn't receive the code?", 'لم يصلك الرمز؟'),
                      style: TextStyle(color: muted, fontSize: 12),
                    ),

                    const SizedBox(height: 7),

                    TextButton(
                      onPressed:
                          secondsRemaining == 0 && !isResending && !isVerifying
                          ? resendCode
                          : null,
                      child: Text(
                        isResending
                            ? context.tr('Sending...', 'جارٍ الإرسال...')
                            : secondsRemaining > 0
                            ? context.tr('Resend code in 00:${secondsRemaining.toString().padLeft(2, '0')}',
                                'إعادة الإرسال بعد 00:${secondsRemaining.toString().padLeft(2, '0')}')
                            : context.tr('Resend code', 'إعادة إرسال الرمز'),
                        style: TextStyle(
                          color: secondsRemaining == 0 ? accent : muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 55),

              // Verify button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: isVerifying || isResending ? null : verifyCode,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: isComplete && !isVerifying
                        ? dark
                        : JsPalette.surfaceAlt,
                    foregroundColor: isComplete && !isVerifying
                        ? JsPalette.surface
                        : muted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: isVerifying
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: dark,
                          ),
                        )
                      : Text(
                          context.tr('Verify & Continue', 'تحقّق وتابع'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 22),

              Center(
                child: TextButton(
                  onPressed: isVerifying || isResending
                      ? null
                      : () => Navigator.maybePop(context),
                  child: Text(
                    context.tr('Change email address', 'تغيير البريد الإلكتروني'),
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
