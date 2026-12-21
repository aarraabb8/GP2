import 'package:flutter/material.dart';

import '../data/backend.dart';
import 'js_components.dart';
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
    BackendIssue.refused when server != null => context.tr(server, 'رفض الخادم الطلب: ${bidi(server)}'),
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
