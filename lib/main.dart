import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/demo/demo_bar.dart';
import 'core/theme/app_settings.dart';
import 'core/theme/app_theme.dart';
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

  // Restore appearance (light/dark/system) and language before first frame.
  await AppSettings.instance.load();

  runApp(const JordanSideApp());
}

class JordanSideApp extends StatelessWidget {
  const JordanSideApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        navigatorKey: _navigatorKey,
        // Arabic switches the whole app to RTL; DemoBar returns the app
        // unchanged unless demo mode is enabled.
        builder: (context, child) => Directionality(
          textDirection: settings.direction,
          child: DemoBar(
            navigatorKey: _navigatorKey,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        title: 'Jordan Side',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: settings.themeMode,
        home: const SplashScreen(),
      ),
    );
  }
}
