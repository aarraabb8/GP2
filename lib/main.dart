import 'dart:async';

import 'package:flutter/material.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'core/demo/demo_bar.dart';
import 'core/demo/demo_mode.dart';
import 'core/theme/app_settings.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/js_palette.dart';
import 'features/authentication/screens/splash_screen.dart';
import 'features/missions/data/mission_catalog.dart';

/// App-wide navigator, also used by the demo bar (demo builds only).
final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The separate demo app never connects to the server.
  if (!kDemoOnlyBuild) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
  }

  // Restore appearance (light/dark/system) and language before first frame.
  await AppSettings.instance.load();

  // Stamp places the server added after this build. Must not delay the start.
  if (!kDemoOnlyBuild) unawaited(MissionCatalog.refresh());

  runApp(const JordanSideApp());
}

class JordanSideApp extends StatefulWidget {
  const JordanSideApp({super.key});

  @override
  State<JordanSideApp> createState() => _JordanSideAppState();
}

class _JordanSideAppState extends State<JordanSideApp> with WidgetsBindingObserver {
  final settings = AppSettings.instance;
  late bool _dark = JsPalette.isDark;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    settings.addListener(_onAppearanceChanged);
  }

  @override
  void dispose() {
    settings.removeListener(_onAppearanceChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _onAppearanceChanged();

  /// Older screens read colours through [JsPalette] instead of the Theme, so
  /// they don't rebuild by themselves when light/dark changes. Rebuild every
  /// element once after a real brightness change (state is kept).
  void _onAppearanceChanged() {
    final dark = JsPalette.isDark;
    if (dark == _dark) return;
    _dark = dark;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void visit(Element e) {
        e.markNeedsBuild();
        e.visitChildren(visit);
      }

      WidgetsBinding.instance.rootElement?.visitChildren(visit);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        navigatorKey: _navigatorKey,
        // Arabic switches the whole app to RTL; DemoBar returns the app
        // unchanged unless demo mode is enabled.
        builder: (context, child) => Directionality(
          textDirection: settings.direction,
          // The phone's text size is followed up to 1.5; beyond that, chips
          // and buttons of a fixed height would cut their words.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: DemoBar(
              navigatorKey: _navigatorKey,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
        title: 'Jordan Side',
        // Date/time pickers, dialogs and tooltips follow the app language.
        locale: settings.isArabic ? const Locale('ar') : const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        // Country names in the phone-code picker follow the app language,
        // so "Saudi" finds Saudi Arabia in English.
        localizationsDelegates: const [
          ...GlobalMaterialLocalizations.delegates,
          CountryLocalizations.delegate,
        ],
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: settings.themeMode,
        home: const SplashScreen(),
      ),
    );
  }
}
