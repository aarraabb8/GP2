import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'interests_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;

  const OtpVerificationScreen({super.key, required this.email});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  static const background = Color(0xFFF8F5EE);
  static const dark = Color(0xFF292724);
  static const accent = Color(0xFFB75A3C);
  static const muted = Color(0xFF8B857B);
  static const borderColor = Color(0xFFE6DED1);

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

  String errorMessage = 'Please enter the complete 6-digit code.';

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
        const SnackBar(content: Text('A new verification code has been sent.')),
      );
    } on AuthException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not resend the code. Please try again.'),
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
        errorMessage = 'Please enter the complete 6-digit code.';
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

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const InterestsScreen()),
          (route) => false,
        );
      } else {
        setState(() {
          showError = true;
          errorMessage =
              'Verification did not create a session. '
              'Please try again.';
        });
      }
    } on AuthException catch (error) {
      if (!mounted) return;

      setState(() {
        showError = true;
        errorMessage = error.message;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        showError = true;
        errorMessage = 'Verification failed. Please try again.';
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
        style: const TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w600,
          color: dark,
        ),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: showError ? accent : borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: accent, width: 1.7),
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
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: borderColor),
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      onPressed: isVerifying || isResending
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.chevron_left,
                        color: dark,
                        size: 25,
                      ),
                    ),
                  ),

                  const Expanded(
                    child: Text(
                      'Verification',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: dark,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(
                    width: 42,
                    child: Text(
                      '2 of 3',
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
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0E5D8),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mark_email_unread_outlined,
                    color: accent,
                    size: 38,
                  ),
                ),
              ),

              const SizedBox(height: 30),

              const Center(
                child: Text(
                  'Check your email',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    color: dark,
                    fontSize: 31,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              const Center(
                child: Text(
                  'We sent a 6-digit verification code to',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 13),
                ),
              ),

              const SizedBox(height: 5),

              Center(
                child: Text(
                  widget.email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 45),

              const Text(
                'Verification code',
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
                children: List.generate(6, (index) => otpField(index)),
              ),

              if (showError) ...[
                const SizedBox(height: 12),
                Text(
                  errorMessage,
                  style: const TextStyle(color: accent, fontSize: 12),
                ),
              ],

              const SizedBox(height: 28),

              // Resend code
              Center(
                child: Column(
                  children: [
                    const Text(
                      "Didn't receive the code?",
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
                            ? 'Sending...'
                            : secondsRemaining > 0
                            ? 'Resend code in 00:${secondsRemaining.toString().padLeft(2, '0')}'
                            : 'Resend code',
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
                        : const Color(0xFFEDE7DA),
                    foregroundColor: isComplete && !isVerifying
                        ? Colors.white
                        : muted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: isVerifying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: dark,
                          ),
                        )
                      : const Text(
                          'Verify & Continue',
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
                      : () => Navigator.pop(context),
                  child: const Text(
                    'Change email address',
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
