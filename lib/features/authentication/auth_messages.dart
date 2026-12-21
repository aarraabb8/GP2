import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/widgets/js_components.dart';

/// Turns a Supabase Auth error into a message in the app's language.
///
/// Supabase answers in English only. Known answers are matched on their
/// wording; anything else gets a general message, so Arabic users never see
/// an untranslated server sentence.
String authErrorText(BuildContext context, AuthException error) {
  final m = error.message.toLowerCase();
  if (m.contains('invalid login credentials')) {
    return context.tr('Incorrect email or password.', 'البريد الإلكتروني أو كلمة المرور غير صحيحة.');
  }
  if (m.contains('email not confirmed')) {
    return context.tr('Please verify your email before logging in.', 'يُرجى تأكيد بريدك الإلكتروني قبل تسجيل الدخول.');
  }
  if (m.contains('already registered') || m.contains('already been registered') || m.contains('already exists')) {
    return context.tr('This email already has an account. Please log in.', 'هذا البريد الإلكتروني مسجّل مسبقًا. يُرجى تسجيل الدخول.');
  }
  if (m.contains('rate limit') || m.contains('for security purposes') || m.contains('too many')) {
    return context.tr('Too many attempts. Please wait a minute and try again.', 'محاولات كثيرة. يُرجى الانتظار دقيقة ثم المحاولة مرة أخرى.');
  }
  if (m.contains('expired') || (m.contains('invalid') && (m.contains('token') || m.contains('otp') || m.contains('link')))) {
    return context.tr('This code or link is invalid or has expired. Request a new one.', 'هذا الرمز أو الرابط غير صالح أو انتهت صلاحيته. اطلب رمزًا جديدًا.');
  }
  if (m.contains('should be different')) {
    return context.tr('Choose a password different from your old one.', 'اختر كلمة مرور مختلفة عن كلمة مرورك السابقة.');
  }
  if (m.contains('password') && (m.contains('at least') || m.contains('weak') || m.contains('characters'))) {
    return context.tr('This password is too weak. Use 8–16 characters with upper and lower case letters, a number and a symbol.',
        'كلمة المرور ضعيفة. استخدم من 8 إلى 16 حرفًا تتضمن أحرفًا كبيرة وصغيرة ورقمًا ورمزًا.');
  }
  if (m.contains('email') && (m.contains('invalid') || m.contains('format'))) {
    return context.tr('Enter a valid email address', 'أدخل بريدًا إلكترونيًا صحيحًا');
  }
  if (m.contains('signups not allowed') || m.contains('signup is disabled')) {
    return context.tr('New sign-ups are closed right now.', 'التسجيل الجديد مغلق حاليًا.');
  }
  if (m.contains('network') || m.contains('socket') || m.contains('failed host lookup') || m.contains('clientexception')) {
    return context.tr('No connection. Check your internet and try again.', 'لا يوجد اتصال. تحقّق من الإنترنت وحاول مرة أخرى.');
  }
  return context.tr('Something went wrong. Please try again.', 'حدث خطأ ما. يُرجى المحاولة مرة أخرى.');
}
