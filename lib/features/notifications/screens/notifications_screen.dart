import 'package:flutter/material.dart';

import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../../guides_providers/widgets/guides_widgets.dart';
import '../../../core/theme/js_palette.dart';
import '../data/notification_store.dart';
import 'notification_list.dart';

/// Notifications (Figma F1/F2): the signed-in user's inbox from the server.
/// Guests and demo mode see the empty state, never invented messages.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final source = NotificationInbox.source;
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
          context.tr('Notifications', 'الإشعارات'),
          style: TextStyle(
            fontSize: 15,
            color: gpInk,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: source != null ? NotificationList(source: source) : Center(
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
              gpTitle(context.tr("You're all caught up", 'لا جديد لديك'), size: 21),
              const SizedBox(height: 8),
              Text(
                context.tr('Booking updates appear here once you sign in.', 'تظهر هنا تحديثات الحجوزات بعد تسجيل الدخول.'),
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
