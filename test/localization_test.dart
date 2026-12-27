import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/authentication/auth_messages.dart';
import 'package:jordan_side/features/authentication/screens/account_recovery_screen.dart';
import 'package:jordan_side/features/authentication/screens/all_set_screen.dart';
import 'package:jordan_side/features/authentication/screens/interests_screen.dart';
import 'package:jordan_side/features/authentication/screens/login_screen.dart';
import 'package:jordan_side/features/authentication/screens/otp_verification_screen.dart';
import 'package:jordan_side/features/authentication/screens/signup_screen.dart';
import 'package:jordan_side/features/authentication/screens/welcome_screen.dart';
import 'package:jordan_side/features/authentication/screens/where_to_screen.dart';
import 'package:jordan_side/features/discover/screens/filters_screen.dart';
import 'package:jordan_side/features/discover/screens/search_screen.dart';
import 'package:jordan_side/features/experiences/screens/experiences_screen.dart';
import 'package:jordan_side/features/guide_partner_signup/guide_partner_signup.dart';
import 'package:jordan_side/features/guides_providers/models/provider_data.dart';
import 'package:jordan_side/features/guides_providers/screens/guide_details_screen.dart';
import 'package:jordan_side/features/guides_providers/screens/local_food_screen.dart';
import 'package:jordan_side/features/guides_providers/screens/package_details_screen.dart';
import 'package:jordan_side/features/guides_providers/screens/provider_details_screen.dart';
import 'package:jordan_side/features/guides_providers/screens/packages_screen.dart';
import 'package:jordan_side/features/guides_providers/screens/reviews_screen.dart';
import 'package:jordan_side/features/guides_providers/screens/transport_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Latin text that may stay in Arabic screens: brand and product names,
/// example values in hints, and units that are the same in both languages.
final _allowedLatin = RegExp(
  r'JordanSide|Google|Apple|Gmail|name@example\.com|example|@|OTP|ID|QR|\+962|4x4|DEMO',
);

bool _hasLatinWord(String text) {
  final cleaned = text.replaceAll(_allowedLatin, '');
  return RegExp(r'[A-Za-z]{2,}').hasMatch(cleaned);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    // Real fonts, so the overflow checks match the app.
    for (final (family, file) in const [
      ('ReadexPro', 'ReadexPro-Regular'),
      ('ReadexPro', 'ReadexPro-Medium'),
      ('ReemKufi', 'ReemKufi-SemiBold'),
      ('CormorantGaramond', 'CormorantGaramond-SemiBold'),
    ]) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    await Supabase.initialize(
      url: 'https://placeholder-test-project.supabase.co',
      publishableKey: 'test-only-placeholder-key',
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
  });

  late String? Function() originalRealUserId;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    originalRealUserId = DemoMode.realUserId;
    DemoMode.realUserId = () => null;
  });
  tearDown(() => DemoMode.realUserId = originalRealUserId);

  Future<void> pump(WidgetTester tester, Widget child, TextDirection direction, {Size size = const Size(360, 740), double scale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: Directionality(textDirection: direction, child: c!),
      ),
      home: child,
    ));
    await tester.pump(const Duration(milliseconds: 300));
  }

  List<String> latinTexts(WidgetTester tester) => [
        for (final t in tester.widgetList<Text>(find.byType(Text, skipOffstage: false)))
          if ((t.data ?? t.textSpan?.toPlainText() ?? '').trim() case final s when s.isNotEmpty && _hasLatinWord(s)) s,
      ];

  group('Auth error messages', () {
    Future<(String, String)> both(WidgetTester tester, String serverMessage) async {
      late String en, ar;
      for (final dir in [TextDirection.ltr, TextDirection.rtl]) {
        await tester.pumpWidget(Directionality(
          textDirection: dir,
          child: Builder(builder: (context) {
            final text = authErrorText(context, AuthException(serverMessage));
            if (dir == TextDirection.ltr) {
              en = text;
            } else {
              ar = text;
            }
            return const SizedBox();
          }),
        ));
      }
      return (en, ar);
    }

    testWidgets('known Supabase answers are mapped in both languages', (tester) async {
      final cases = {
        'Invalid login credentials': ('Incorrect email or password.', 'البريد الإلكتروني أو كلمة المرور غير صحيحة.'),
        'Email not confirmed': ('Please verify your email before logging in.', 'يُرجى تأكيد بريدك الإلكتروني قبل تسجيل الدخول.'),
        'User already registered': ('This email already has an account. Please log in.', 'هذا البريد الإلكتروني مسجّل مسبقًا. يُرجى تسجيل الدخول.'),
        'Token has expired or is invalid': ('This code or link is invalid or has expired. Request a new one.',
            'هذا الرمز أو الرابط غير صالح أو انتهت صلاحيته. اطلب رمزًا جديدًا.'),
        'Email rate limit exceeded': ('Too many attempts. Please wait a minute and try again.',
            'محاولات كثيرة. يُرجى الانتظار دقيقة ثم المحاولة مرة أخرى.'),
        'For security purposes, you can only request this after 42 seconds.': ('Too many attempts. Please wait a minute and try again.',
            'محاولات كثيرة. يُرجى الانتظار دقيقة ثم المحاولة مرة أخرى.'),
        'New password should be different from the old password.': ('Choose a password different from your old one.',
            'اختر كلمة مرور مختلفة عن كلمة مرورك السابقة.'),
        'Signups not allowed for this instance': ('New sign-ups are closed right now.', 'التسجيل الجديد مغلق حاليًا.'),
      };
      for (final MapEntry(key: server, value: (wantEn, wantAr)) in cases.entries) {
        final (en, ar) = await both(tester, server);
        expect(en, wantEn, reason: server);
        expect(ar, wantAr, reason: server);
      }
    });

    testWidgets('an unknown server sentence is never shown in English to Arabic users', (tester) async {
      final (en, ar) = await both(tester, 'Database error saving new user');
      expect(en, 'Something went wrong. Please try again.');
      expect(_hasLatinWord(ar), isFalse);
    });
  });

  group('Arabic screens have no English text and do not overflow', () {
    final screens = <String, Widget Function()>{
      'welcome': () => WelcomeScreen(),
      'login': () => const LoginScreen(),
      'sign-up': () => const SignUpScreen(),
      'email code': () => const OtpVerificationScreen(email: 'name@example.com'),
      'password recovery': () => const AccountRecoveryScreen(),
      'interests': () => const InterestsScreen(),
      'where to': () => const WhereToScreen(),
      'picked for you': () => const AllSetScreen(),
      'guide sign-up': () => const GuidePartnerSignupScreen(role: SignupRole.guide),
      'partner sign-up': () => const GuidePartnerSignupScreen(role: SignupRole.partner),
      'search': () => const SearchScreen(),
      // Shown in a bottom sheet in the app, which supplies the Material.
      'filters': () => const Scaffold(body: FiltersScreen()),
      'experiences': () => const ExperiencesScreen(),
      'transport': () => const TransportScreen(),
      'home kitchens': () => const LocalFoodScreen(),
      'packages': () => const PackagesScreen(),
      'reviews': () => const ReviewsScreen(),
      'guide details': () => const GuideDetailsScreen(),
      'package details': () => PackageDetailsScreen(),
      'transport provider': () => ProviderDetailsScreen(service: transportServices.first),
      'food provider': () => ProviderDetailsScreen(service: foodServices.first),
    };
    for (final MapEntry(key: name, value: build) in screens.entries) {
      testWidgets(name, (tester) async {
        await pump(tester, build(), TextDirection.rtl);
        expect(tester.takeException(), isNull, reason: 'layout error in Arabic');
        // The welcome screen names the other language in that language.
        expect(latinTexts(tester).where((t) => t != 'English'), isEmpty);
        // Every phone: the smallest, large text, a big phone and on its side.
        for (final (size, scale) in const [(Size(320, 568), 1.0), (Size(320, 568), 1.5), (Size(480, 960), 1.0), (Size(740, 360), 1.0)]) {
          for (final dir in TextDirection.values) {
            await tester.pumpWidget(const SizedBox());
            await pump(tester, build(), dir, size: size, scale: scale);
            expect(tester.takeException(), isNull, reason: '$size, text $scale, ${dir.name}');
          }
        }
      });
    }

    testWidgets('switching language updates the screen without a restart', (tester) async {
      await pump(tester, const LoginScreen(), TextDirection.ltr);
      expect(find.text('Forgot password?'), findsOneWidget);
      await pump(tester, const LoginScreen(), TextDirection.rtl);
      expect(find.text('Forgot password?'), findsNothing);
      expect(find.text('نسيت كلمة المرور؟'), findsOneWidget);
    });
  });
}
