import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/server_messages.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../activities/data/activity_store.dart';
import '../../activities/screens/activity_screens.dart';
import '../../activities/screens/group_screens.dart';
import '../../bookings/screens/booking_messages_screens.dart';
import '../../bookings/screens/my_bookings_screen.dart';
import '../../bookings/widgets/booking_widgets.dart';
import '../../cooks/data/cook_store.dart';
import '../../cooks/screens/cook_screens.dart';
import '../../experience_requests/data/experience_store.dart';
import '../../experience_requests/screens/local_screens.dart';
import '../../experience_requests/screens/traveller_screens.dart';
import '../../provider/provider_workspace_screen.dart';
import '../../transport/data/ride_store.dart';
import '../../transport/screens/ride_screens.dart';
import '../data/notification_store.dart';

/// The signed-in user's notifications from the server, newest first.
class NotificationList extends StatefulWidget {
  const NotificationList({super.key, required this.source});
  final NotificationSource source;

  @override
  State<NotificationList> createState() => _NotificationListState();
}

class _NotificationListState extends State<NotificationList> {
  List<AppNotification>? _items;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await widget.source.load();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// Where a notification leads. Booking messages carry no link the app could
  /// follow to one booking, so they open the list that holds it.
  static Widget? _target(AppNotification n) {
    final id = n.data['request_id'] ?? n.data['activity_id'] ?? n.data['order_id'] ?? n.data['ride_id'];
    return switch (n.type) {
        'booking_confirmed' || 'booking_declined' || 'booking_cancelled' || 'review_prompt' || 'complaint_resolved' || 'checked_in' =>
          const MyBookingsScreen(),
        'booking_requested' || 'booking_new' || 'trip_review' => const ProviderWorkspaceScreen(),
        'booking_message' => const ConversationsScreen(),
        'group_review' => const MyGroupScreen(),
        'activity_joined' || 'activity_left' || 'activity_review' when id is String => ManageActivityScreen(activityId: id),
        'activity_changed' || 'activity_cancelled' when id is String => ActivityScreen(activityId: id),
        'food_order' || 'food_cancelled' || 'ride_request' || 'ride_cancelled' || 'ride_offer_review' => const ProviderWorkspaceScreen(),
        'food_accepted' || 'food_declined' || 'food_cooked' || 'food_onway' || 'food_delivered' when id is String => FoodOrderStatusScreen(orderId: id),
        'ride_accepted' || 'ride_declined' || 'ride_finished' when id is String => RideStatusScreen(rideId: id),
        'experience_offer' when id is String => ExperienceRequestScreen(requestId: id),
        'experience_request' || 'experience_chosen' when id is String => TravellerRequestScreen(requestId: id),
        'experience_not_chosen' || 'experience_closed' || 'experience_done' => const TravellerRequestsScreen(showOffers: true),
        // Either side can get these.
        'experience_cancelled' || 'experience_removed' when id is String =>
          ExperienceStore.instance.request(id) != null ? ExperienceRequestScreen(requestId: id) : TravellerRequestScreen(requestId: id),
        _ => null,
      };
  }

  Future<void> _open(AppNotification n) async {
    // Which side the person is on is known only after loading.
    if (n.type.startsWith('experience_')) await ExperienceStore.instance.reload();
    if (!mounted) return;
    final target = _target(n);
    if (!n.isRead) await _markRead(n);
    if (target == null || !await _ready(target)) return;
    if (mounted) {
      // The workspace has its own bottom bar, so it covers the tabs.
      await Navigator.of(context, rootNavigator: target is ProviderWorkspaceScreen)
          .push(MaterialPageRoute<void>(builder: (_) => target));
    }
  }

  /// Some screens show only what their store holds: load it first.
  Future<bool> _ready(Widget target) async {
    final bool found;
    switch (target) {
      case FoodOrderStatusScreen(:final orderId):
        await CookStore.instance.ensureLoaded();
        found = CookStore.instance.order(orderId) != null;
      case RideStatusScreen(:final rideId):
        await RideStore.instance.ensureLoaded();
        found = RideStore.instance.rides.any((r) => r.id == rideId);
      case ManageActivityScreen(:final activityId):
        await ActivityStore.instance.loadGroup();
        found = ActivityStore.instance.isMine(activityId);
      case ExperienceRequestScreen(:final requestId):
        found = ExperienceStore.instance.request(requestId) != null;
      case TravellerRequestScreen(:final requestId):
        found = ExperienceStore.instance.forLocal(requestId) != null;
      default:
        found = true;
    }
    if (!found && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('Could not open this now. Try again.', 'ما قدرنا نفتحها هسا. جرّب كمان مرة.'))));
    }
    return found;
  }

  Future<void> _markRead(AppNotification n) async {
    final message = ScaffoldMessenger.of(context);
    try {
      await widget.source.markRead(n.id);
      if (!mounted) return;
      setState(() => _items = [for (final i in _items!) i.id == n.id ? i.asRead() : i]);
    } on Object catch (e) {
      if (mounted) message.showSnackBar(SnackBar(content: Text(backendMessage(context, e))));
    }
  }

  static IconData _icon(String type) => switch (type) {
        'booking_confirmed' => Icons.event_available_outlined,
        'checked_in' => Icons.how_to_reg_outlined,
        'booking_declined' || 'booking_cancelled' => Icons.event_busy_outlined,
        'booking_requested' || 'booking_new' => Icons.inbox_outlined,
        'booking_message' => Icons.chat_bubble_outline,
        'experience_offer' => Icons.local_offer_outlined,
        'experience_request' => Icons.record_voice_over_outlined,
        'experience_chosen' || 'experience_done' => Icons.check_circle_outline,
        'experience_not_chosen' || 'experience_closed' || 'experience_cancelled' || 'experience_removed' => Icons.event_busy_outlined,
        'review_prompt' => Icons.star_outline,
        'trip_review' => Icons.fact_check_outlined,
        'new_complaint' || 'complaint_resolved' => Icons.report_outlined,
        'account_suspended' || 'provider_suspended' => Icons.block_outlined,
        _ => Icons.notifications_none,
      };

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (items == null && _error == null) return const Center(child: CircularProgressIndicator());
    return JsReadableWidth(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
          if (_error != null) ...[BackendErrorNotice(error: _error!, onRetry: _load), const SizedBox(height: 12)],
          if (items != null && items.isEmpty)
            StateMessage(
              icon: Icons.notifications_none,
              title: context.tr('You’re all caught up', 'لا جديد لديك'),
              body: context.tr('Booking updates and complaint results will appear here.', 'ستظهر هنا تحديثات الحجوزات ونتائج الشكاوى.'),
            ),
          for (final n in items ?? const <AppNotification>[]) _tile(context, n),
        ]),
      ),
    );
  }

  Widget _tile(BuildContext context, AppNotification n) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: JsCard(
        onTap: () => _open(n),
        color: n.isRead ? c.surface : c.oliveTint,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(_icon(n.type), size: 22, color: c.textBrand),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              JsLabel(context.tr(n.title, notificationTitleAr(n.title)), role: JsText.labelL),
              if (n.body.isNotEmpty) JsLabel(bidi(context.tr(n.body, notificationBodyAr(n.body))), role: JsText.bodyM, color: c.textSecondary),
              const SizedBox(height: 4),
              JsLabel(jsDate(context, n.createdAt, time: true), role: JsText.bodyS, color: c.textTertiary),
            ]),
          ),
          if (!n.isRead) JsBadge(context.tr('New', 'جديد'), tone: JsTone.brand),
          if (_target(n) != null) Icon(Icons.chevron_right, size: 20, color: c.textTertiary),
        ]),
      ),
    );
  }
}
