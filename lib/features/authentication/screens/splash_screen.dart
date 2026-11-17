import 'dart:async';

import 'package:flutter/material.dart';
import 'auth_gate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.nextScreenBuilder});

  /// Builds the screen shown after the splash delay. Defaults to [AuthGate];
  /// tests override it so they don't need a live Supabase connection.
  final WidgetBuilder? nextScreenBuilder;

  /// How long the splash stays on screen before moving on.
  static const Duration displayDuration = Duration(seconds: 3);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // A cancellable Timer (not Future.delayed) so leaving the splash early
    // doesn't fire a navigation on a disposed screen.
    _timer = Timer(SplashScreen.displayDuration, _openAuthGate);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _openAuthGate() {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: widget.nextScreenBuilder ?? (context) => const AuthGate(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/jordan.png.jpg', fit: BoxFit.cover),

          Container(color: Colors.black.withValues(alpha: 0.30)),

          SafeArea(
            child: Align(
              alignment: const Alignment(0, -0.45),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.landscape_outlined,
                    color: Colors.white,
                    size: 70,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'JordanSide',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Discover the hidden side of Jordan',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
