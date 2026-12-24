import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/navigation/root_shell.dart';
import 'welcome_screen.dart';

/// Chooses the first screen from the sign-in state:
/// signed out → Welcome, signed in → Home.
///
/// The interests questions are not opened from here. Only creating an account
/// opens them (sign-up and its code screen), so they appear once and never on
/// a later login, even when they were not finished.
///
/// It stays at the bottom of the stack, so a session that ends (log out or a
/// refused refresh) brings the user back to Welcome.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final StreamSubscription<AuthState> _subscription;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _userChanged();
    _subscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (_) => _userChanged(),
      // For example a token refresh while offline: the session is still there.
      onError: (Object _) {},
    );
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  void _userChanged() {
    final id = Supabase.instance.client.auth.currentUser?.id;
    // Token refreshes and profile edits must not rebuild Home.
    if (id != _userId) setState(() => _userId = id);
  }

  @override
  Widget build(BuildContext context) =>
      _userId == null ? const WelcomeScreen() : const RootShell();
}
