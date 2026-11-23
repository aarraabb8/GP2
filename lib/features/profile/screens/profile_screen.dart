import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/demo/demo_bar.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/theme/app_settings.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../authentication/screens/welcome_screen.dart';
import '../../discover/widgets/discover_widgets.dart';
import '../../guides_providers/widgets/guides_widgets.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../discover/screens/saved_screen.dart';
import '../../missions/screens/sync_status_screen.dart';
import '../../missions/widgets/mission_entry.dart';
import '../../../core/widgets/js_back_button.dart';

/// Profile tab (Figma G1) with account identity and log out (G12).
///
/// In demo mode it shows the local demo identity and "Exit demo" instead of a
/// real sign-out; it never touches Supabase while demo mode is active.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  ({String name, String subtitle, bool demo}) _identity() {
    if (DemoMode.isActive) {
      return (
        name: 'Demo explorer',
        subtitle: 'Local demo account · not signed in',
        demo: true,
      );
    }
    final user = Supabase.instance.client.auth.currentUser;
    final meta = user?.userMetadata ?? const {};
    final first = (meta['first_name'] ?? '').toString().trim();
    final last = (meta['last_name'] ?? '').toString().trim();
    final full = '$first $last'.trim();
    return (
      name: full.isEmpty ? 'Traveller' : full,
      subtitle: user?.email ?? '',
      demo: false,
    );
  }

  Future<void> _logOut(BuildContext context, {required bool demo}) async {
    // The root navigator: Profile lives inside a tab's own navigator.
    final navigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    if (demo) {
      exitDemo(navigator);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can log back in at any time.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: gpClay),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await Supabase.instance.client.auth.signOut();
    } on AuthException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final settings = AppSettings.instance;
    final me = _identity();
    final initials = me.name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

    return Scaffold(
      backgroundColor: c.canvas,
      bottomNavigationBar: DiscoverNav(selected: 4, onTap: (_) {}),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              JsLabel(context.tr('Profile', 'حسابي'), role: JsText.h1),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.oliveTint,
                  borderRadius: BorderRadius.circular(JsRadius.xl),
                  border: Border.all(color: c.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.borderBrass),
                      ),
                      child: JsLabel(initials,
                          role: JsText.h3, color: c.textOnBrand),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          JsLabel(me.name, role: JsText.h2, maxLines: 1),
                          const SizedBox(height: 2),
                          JsLabel(me.subtitle,
                              role: JsText.bodyS, color: c.textSecondary),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _section(context, [
                _row(context, Icons.map_outlined, 'My trips',
                    () => openDiscoverTab(context, 3, current: 4)),
                _row(context, Icons.favorite_border, 'Saved places',
                    () => gpOpen(context, const SavedScreen())),
                _row(context, Icons.cloud_sync_outlined,
                    context.tr('Offline & sync', 'دون اتصال والمزامنة'),
                    () => gpOpen(context, const SyncStatusScreen()),
                    subtitle: missionsSummary(context)),
                _row(context, Icons.notifications_none, 'Notifications',
                    () => gpOpen(context, const NotificationsScreen())),
              ]),
              const SizedBox(height: 16),
              JsKicker(context.tr('APPEARANCE & LANGUAGE')),
              const SizedBox(height: 10),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('System'),
                    icon: Icon(Icons.brightness_auto_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (s) => settings.setThemeMode(s.first),
              ),
              const SizedBox(height: 10),
              SegmentedButton<AppLanguage>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: AppLanguage.english,
                    label: Text('English'),
                  ),
                  ButtonSegment(
                    value: AppLanguage.arabic,
                    label: Text('العربية'),
                  ),
                ],
                selected: {settings.language},
                onSelectionChanged: (s) => settings.setLanguage(s.first),
              ),
              const SizedBox(height: 16),
              _section(context, [
                _row(
                  context,
                  me.demo ? Icons.science_outlined : Icons.logout,
                  me.demo ? 'Exit demo' : 'Log out',
                  () => _logOut(context, demo: me.demo),
                  danger: true,
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, List<Widget> rows) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.js.surface,
          borderRadius: BorderRadius.circular(JsRadius.xl),
          border: Border.all(color: context.js.border),
        ),
        child: Column(children: rows),
      );

  Widget _row(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool danger = false,
    String? subtitle,
  }) {
    final c = context.js;
    final color = danger ? c.danger : c.textPrimary;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label,
          style: JsType.of(context, JsText.labelL, color: color)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle,
              style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
      trailing: danger
          ? null
          : JsForwardIcon(color: c.textSecondary),
      onTap: onTap,
    );
  }
}
