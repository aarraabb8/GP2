import 'package:flutter/material.dart';

import '../../../core/widgets/js_back_button.dart';
import '../../guides_providers/widgets/guides_widgets.dart';
import '../../../core/theme/js_palette.dart';

/// Notifications (Figma F1/F2). There is no notification service yet, so this
/// shows the designed empty state (F2) rather than invented messages.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gpCream,
      appBar: AppBar(
        backgroundColor: gpCream,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leadingWidth: 64,
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 16, top: 4, bottom: 4),
          child: JsBackButton(),
        ),
        title: Text(
          'Notifications',
          style: TextStyle(
            fontSize: 15,
            color: gpInk,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: JsPalette.surfaceAlt,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.notifications_none,
                  size: 38,
                  color: gpClay,
                ),
              ),
              const SizedBox(height: 18),
              gpTitle("You're all caught up", size: 21),
              const SizedBox(height: 8),
              Text(
                'Booking updates, trip reminders and messages will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: gpSoft, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
