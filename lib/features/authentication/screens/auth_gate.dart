import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/navigation/root_shell.dart';
import 'welcome_screen.dart';
import 'interests_screen.dart';
import 'onboarding_storage.dart';

/// Signed-out users see Welcome and signed-in users see Home.
/// Email signup retains its existing onboarding flow. Google's new
/// accounts open the interests screen once, after the OAuth callback.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final StreamSubscription<AuthState> _subscription;
  String? _userId;
  String? _googleCheckedFor;
  bool _checkingOnboarding = false;

  @override
  void initState() {
    super.initState();
    _userChanged();
    _subscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (_) => _userChanged(),
      // A refresh can fail offline while the session is still available.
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
    if (id != _userId && mounted) {
      setState(() {
        _userId = id;
        _googleCheckedFor = null;
      });
    }
  }

  Future<void> _checkGoogleOnboarding() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (!mounted ||
        user == null ||
        _checkingOnboarding ||
        _googleCheckedFor == user.id ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }

    if (user.appMetadata['provider'] != 'google') {
      _googleCheckedFor = user.id;
      return;
    }

    _checkingOnboarding = true;
    try {
      final completed = await OnboardingStorage.isCompletedFor(user);
      final started = await OnboardingStorage.hasStartedGoogleOnboarding(user);

      if (!mounted ||
          _userId != user.id ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }

      _googleCheckedFor = user.id;
      if (!completed && !started) {
        unawaited(OnboardingStorage.markGoogleOnboardingStarted(user.id));
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(builder: (_) => const InterestsScreen()),
        );
      }
    } on Exception {
      // A failed local preference read should not block access to Home.
    } finally {
      _checkingOnboarding = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_userId == null) {
      return const WelcomeScreen();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_checkGoogleOnboarding());
      }
    });
    return const RootShell();
  }
}