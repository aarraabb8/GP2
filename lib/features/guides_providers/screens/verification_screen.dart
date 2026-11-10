import 'package:flutter/material.dart';
import '../widgets/guides_widgets.dart';

class VerificationScreen extends StatelessWidget {
  const VerificationScreen({super.key});
  @override
  Widget build(BuildContext context) => GpPage(
    title: 'Verified guide',
    children: [
      const SizedBox(height: 18),
      const Center(
        child: Icon(Icons.verified_user_outlined, color: gpClay, size: 55),
      ),
      const SizedBox(height: 20),
      gpTitle('Verified guide'),
      const SizedBox(height: 12),
      ...[
        'National ID checked',
        'Certification reviewed',
        'Approved by admin',
      ].map(
        (x) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.verified_outlined, color: gpClay, size: 18),
              const SizedBox(width: 12),
              gpText(x),
            ],
          ),
        ),
      ),
      const SizedBox(height: 20),
      gpButton('Got it', () => Navigator.of(context).pop()),
    ],
  );
}
