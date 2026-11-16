JordanSide — Guides & Providers (C screens)

Copy lib/features/guides_providers into your existing lib/features directory.
Use: import 'package:jordan_side/features/guides_providers/screens/guides_screen.dart';
Open: gpOpen(context, const GuidesScreen()); (or Navigator.push).
Entry screens: GuidesScreen, PackagesScreen, TransportScreen, LocalFoodScreen.
All screens have their own real widget implementations; shared helpers are in widgets/.
Demo data in models/; replace with Supabase later.
Images use existing assets/images/discover/ paths; ensure your pubspec.yaml includes those assets.
No changes to main.dart or existing Discover code.
