import 'package:flutter/material.dart';

import '../data/backend.dart';
import '../data/live_service.dart';
import 'js_components.dart';
import 'server_messages.dart';
import 'v5_kit.dart';

/// Plain sentence for a failed server call. The server's own sentences are
/// English only, so Arabic gets a short lead-in before them.
String backendMessage(BuildContext context, Object error) {
  if (error is! BackendFailure) return context.tr('Something went wrong. Please try again.', 'حدث خطأ. حاول مرة أخرى.');
  final server = error.message;
  return switch (error.issue) {
    BackendIssue.signedOut => context.tr('Sign in to use this.', 'سجّل الدخول لاستخدام هذه الميزة.'),
    BackendIssue.offline => context.tr('Can’t reach JordanSide. Check your connection and try again.', 'تعذّر الوصول إلى JordanSide. تحقق من الاتصال وحاول مجددًا.'),
    BackendIssue.notAllowed => context.tr('Your account is not allowed to do this.', 'حسابك غير مخوّل لهذا الإجراء.'),
    BackendIssue.refused when server != null => context.tr(server, serverMessageAr(server) ?? 'رفض الخادم الطلب: ${bidi(server)}'),
    _ => context.tr('Something went wrong on our side. Please try again.', 'حدث خطأ من جهتنا. حاول مرة أخرى.'),
  };
}

/// Error notice with a retry link.
class BackendErrorNotice extends StatelessWidget {
  const BackendErrorNotice({super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => JsNotice(
        tone: JsTone.danger,
        icon: Icons.cloud_off_outlined,
        title: backendMessage(context, error),
        action: context.tr('Try again', 'حاول مجددًا'),
        onAction: onRetry,
      );
}

/// Runs one step and shows why it failed. True when it worked.
Future<bool> tryServer(BuildContext context, Future<void> Function() step) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await step();
    return true;
  } catch (e) {
    if (context.mounted) messenger.showSnackBar(SnackBar(content: Text(backendMessage(context, e))));
    return false;
  }
}

/// A spinner while a service loads, or why it did not. Nothing otherwise.
class ServiceLoadState extends StatelessWidget {
  const ServiceLoadState({super.key, required this.store, required this.retry, this.waiting = false});
  final LiveService store;

  /// Something more than the store's own list is still missing.
  final bool waiting;
  final Future<void> Function() retry;

  @override
  Widget build(BuildContext context) => switch (waiting && store.phase == ServicePhase.live ? (store.failure == null ? ServicePhase.checking : ServicePhase.failed) : store.phase) {
        ServicePhase.checking => const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())),
        ServicePhase.failed => JsNotice(
            tone: JsTone.warning,
            icon: Icons.cloud_off_outlined,
            title: context.tr('This could not be loaded', 'ما قدرنا نحمّل هالصفحة'),
            text: backendMessage(context, store.failure!),
            action: context.tr('Try again', 'حاول مجددًا'),
            onAction: retry,
          ),
        _ => const SizedBox.shrink(),
      };
}

/// Shown to a guest where the step needs an account.
class SignInToUse extends StatelessWidget {
  const SignInToUse({super.key});

  @override
  Widget build(BuildContext context) => JsNotice(
        tone: JsTone.brand,
        icon: Icons.login,
        title: context.tr('Sign in to continue', 'سجّل دخولك عشان تكمّل'),
        text: context.tr('You can look around as a guest. Sending needs your account.', 'بتقدر تتصفح كضيف. الإرسال بده حسابك.'),
      );
}

/// No money moves in the app: the person who offers the service is paid
/// directly. [arrival]: when the food is delivered.
class PayDirectNotice extends StatelessWidget {
  const PayDirectNotice({super.key, required this.who, this.arrival = false});
  final String who;
  final bool arrival;

  @override
  Widget build(BuildContext context) => JsNotice(
        tone: JsTone.neutral,
        icon: Icons.payments_outlined,
        title: arrival ? context.tr('Pay $who when it arrives', 'ادفع لـ $who لما يوصل') : context.tr('Pay $who directly', 'ادفع لـ $who مباشرة'),
        text: context.tr('Nothing is paid in the app.', 'ما في دفع من خلال التطبيق.'),
      );
}

/// Same rule as the server: 9 to 16 digits or spaces, with an optional +.
bool phoneLooksRight(String s) => RegExp(r'^\+?[0-9 ]{9,16}$').hasMatch(s.trim());

class PhoneField extends StatelessWidget {
  const PhoneField({super.key, required this.controller, this.helper});
  final TextEditingController controller;
  final String? helper;

  @override
  Widget build(BuildContext context) => TextField(
        key: const ValueKey('phone'),
        controller: controller,
        keyboardType: TextInputType.phone,
        maxLength: 20,
        decoration: InputDecoration(
          labelText: context.tr('Your phone number', 'رقم تلفونك'),
          helperText: helper ?? context.tr('Shown only after your request is accepted.', 'بيظهر بس بعد ما ينقبل طلبك.'),
          helperMaxLines: 2,
        ),
      );
}
