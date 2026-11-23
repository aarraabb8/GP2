import 'package:flutter/material.dart';

import '../widgets/guides_widgets.dart';
import '../../../core/theme/js_palette.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  bool identityVerified = true;
  bool licenseVerified = true;
  bool phoneVerified = true;

  @override
  Widget build(BuildContext context) {
    return GpPage(
      title: 'Verification',
      children: [
        const SizedBox(height: 10),

        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: gpGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.verified_user_outlined,
              size: 42,
              color: gpClay,
            ),
          ),
        ),

        const SizedBox(height: 20),

        Center(child: gpTitle('Verified Provider', size: 23)),

        const SizedBox(height: 10),

        Center(
          child: gpText(
            'This provider has completed the '
            'verification process.',
            size: 12,
            color: gpSoft,
          ),
        ),

        const SizedBox(height: 25),

        gpText('Verification details', size: 17, weight: FontWeight.bold),

        const SizedBox(height: 14),

        _verificationItem(
          icon: Icons.badge_outlined,
          title: 'Identity verification',
          subtitle: 'Government ID reviewed',
          verified: identityVerified,
        ),

        const SizedBox(height: 10),

        _verificationItem(
          icon: Icons.description_outlined,
          title: 'License verification',
          subtitle: 'Provider documents reviewed',
          verified: licenseVerified,
        ),

        const SizedBox(height: 10),

        _verificationItem(
          icon: Icons.phone_android_outlined,
          title: 'Phone verification',
          subtitle: 'Contact number confirmed',
          verified: phoneVerified,
        ),

        const SizedBox(height: 25),

        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: gpGreen,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: gpClay, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: gpText(
                  'Verification helps build trust '
                  'between travelers and local providers.',
                  size: 12,
                  color: gpInk,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),
      ],

      bottom: gpButton('Done', () {
        Navigator.of(context).maybePop();
      }),
    );
  }

  Widget _verificationItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool verified,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: JsPalette.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: gpLine),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: gpGreen,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: gpClay, size: 23),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                gpText(title, size: 13, weight: FontWeight.bold),
                const SizedBox(height: 5),
                gpText(subtitle, size: 10, color: gpSoft),
              ],
            ),
          ),

          Icon(
            verified ? Icons.check_circle : Icons.pending_outlined,
            color: verified ? gpClay : gpSoft,
            size: 22,
          ),
        ],
      ),
    );
  }
}
