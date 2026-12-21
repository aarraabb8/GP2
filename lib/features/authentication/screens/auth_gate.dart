import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/js_colors.dart';
import 'interests_screen.dart';
import 'onboarding_storage.dart';
import 'welcome_screen.dart';

/// Chooses the first screen from the sign-in state:
/// signed out → Welcome, signed in without onboarding → onboarding,
/// signed in with onboarding done → Home.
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

  /// Null while the answer is being read.
  bool? _onboarded;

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

  Future<void> _userChanged() async {
    final user = Supabase.instance.client.auth.currentUser;
    // Token refreshes and profile edits must not rebuild Home.
    if (user?.id == _userId) return;
    setState(() {
      _userId = user?.id;
      _onboarded = null;
    });
    if (user == null) return;
    var done = false;
    try {
      done = await OnboardingStorage.isCompletedFor(user);
    } on Exception {
      // Unreadable local data: ask the questions again.
    }
    if (mounted && _userId == user.id) setState(() => _onboarded = done);
  }

  @override
  Widget build(BuildContext context) {
    if (_userId == null) return const WelcomeScreen();
    return switch (_onboarded) {
      null => Scaffold(
          backgroundColor: context.js.canvas,
          body: const Center(child: CircularProgressIndicator()),
        ),
      true => const RootShell(),
      false => const InterestsScreen(),
    };
  }
}
