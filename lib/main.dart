import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/authentication/screens/splash_screen.dart';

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
