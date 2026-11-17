import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/demo/demo_bar.dart';
import '../../../core/demo/demo_mode.dart';
import '../../authentication/screens/welcome_screen.dart';
import '../../discover/widgets/discover_widgets.dart';
import '../../guides_providers/widgets/guides_widgets.dart';
import '../../notifications/screens/notifications_screen.dart';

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
    final navigator = Navigator.of(context);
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
    final me = _identity();
    final initials = me.name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

    return Scaffold(
      backgroundColor: gpCream,
      bottomNavigationBar: DiscoverNav(selected: 4, onTap: (_) {}),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            gpTitle('Profile', size: 30),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF6EBDD), Color(0xFFEBD6BC)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: gpClay,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        gpTitle(me.name, size: 19),
                        const SizedBox(height: 4),
                        gpText(me.subtitle, color: gpSoft),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _section([
              _row(Icons.map_outlined, 'My trips',
                  () => openDiscoverTab(context, 2, current: 4)),
              _row(Icons.favorite_border, 'Saved places',
                  () => openDiscoverTab(context, 3, current: 4)),
              _row(Icons.notifications_none, 'Notifications',
                  () => gpOpen(context, const NotificationsScreen())),
            ]),
            const SizedBox(height: 16),
            _section([
              _row(
                me.demo ? Icons.science_outlined : Icons.logout,
                me.demo ? 'Exit demo' : 'Log out',
                () => _logOut(context, demo: me.demo),
                danger: true,
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _section(List<Widget> rows) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: gpLine),
        ),
        child: Column(children: rows),
      );

  Widget _row(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool danger = false,
  }) =>
      ListTile(
        leading: Icon(icon, color: danger ? gpClay : gpInk),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: danger ? gpClay : gpInk,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: danger
            ? null
            : const Icon(Icons.chevron_right, color: gpSoft),
        onTap: onTap,
      );
}
