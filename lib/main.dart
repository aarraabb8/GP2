import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/demo/demo_bar.dart';
import 'features/authentication/screens/splash_screen.dart';

/// App-wide navigator, also used by the demo bar (demo builds only).
final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://nwtrhomjfaazotlvnjju.supabase.co',
    publishableKey: 'sb_publishable_NdSYeB9EPlv2PpAFiqnH3Q_V-p1owkx',
  );

  runApp(const JordanSideApp());
}

class JordanSideApp extends StatelessWidget {
  const JordanSideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      // DemoBar returns the app unchanged unless demo mode is enabled.
      builder: (context, child) => DemoBar(
        navigatorKey: _navigatorKey,
        child: child ?? const SizedBox.shrink(),
      ),
      title: 'Jordan Side',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF8F5EE),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB75A3C)),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}
