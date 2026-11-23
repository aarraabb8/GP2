import 'package:flutter/material.dart';
import '../../bookings/screens/my_bookings_screen.dart';
import '../../../core/widgets/js_components.dart';

import '../../discover/widgets/discover_widgets.dart';
import '../../guides_providers/widgets/guides_widgets.dart';
import '../../missions/screens/trip_history_screen.dart';
import '../data/trip_plan_store.dart';
import '../models/trip_plan.dart';
import 'trip_details_screen.dart';
import '../../../core/theme/js_palette.dart';

/// "Trips" tab (Figma D17–D19): planned trips saved on this device, plus the
/// Completed / Cancelled tabs that will hold real bookings once booking exists.
class MyTripsScreen extends StatefulWidget {
  const MyTripsScreen({super.key});

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  final store = TripPlanStore.instance;
  int tab = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await store.ensureLoaded();
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: gpCream,
      bottomNavigationBar: DiscoverNav(selected: 3, onTap: (_) {}),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              children: [
                gpTitle('My trips', size: 30),
                const SizedBox(height: 4),
                gpText(
                  'Plans are saved on this device until booking is available.',
                  color: gpSoft,
                ),
                const SizedBox(height: 14),
                Material(
                  color: JsPalette.surface,
                  borderRadius: BorderRadius.circular(18),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: gpLine),
                    ),
                    leading: const Icon(Icons.confirmation_number_outlined),
                    title: Text(context.tr('My bookings', 'حجوزاتي')),
                    subtitle: Text(context.tr('Group trips, private guides, cancellations', 'الرحلات الجماعية والمرشدون الخاصون والإلغاء')),
                    onTap: () => gpOpen(context, const MyBookingsScreen()),
                  ),
                ),
                const SizedBox(height: 10),
                Material(
                  color: JsPalette.surface,
                  borderRadius: BorderRadius.circular(18),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: gpLine),
                    ),
                    leading: const Icon(Icons.photo_library_outlined),
                    title: const Text('Trip history'),
                    subtitle: const Text('Your private mission photos'),
                    trailing: const Icon(Icons.lock_outline, size: 18),
                    onTap: () => gpOpen(context, const TripHistoryScreen()),
                  ),
                ),
                const SizedBox(height: 16),
                _Tabs(
                  selected: tab,
                  labels: const ['Planned', 'Completed', 'Cancelled'],
                  onChanged: (i) => setState(() => tab = i),
                ),
                const SizedBox(height: 16),
                if (loading)
                  Padding(
                    padding: EdgeInsets.only(top: 60),
                    child: Center(
                      child: CircularProgressIndicator(color: gpClay),
                    ),
                  )
                else if (tab == 0 && store.plans.isEmpty)
                  _EmptyState(
                    icon: Icons.map_outlined,
                    title: 'No trips planned yet',
                    message:
                        'Pick a destination and tap "Plan your trip" to start one.',
                    action: 'Explore destinations',
                    onAction: () => openDiscoverTab(context, 1, current: 2),
                  )
                else if (tab == 0)
                  ...store.plans.map((plan) => _TripCard(plan: plan))
                else
                  _EmptyState(
                    icon: tab == 1
                        ? Icons.verified_outlined
                        : Icons.event_busy_outlined,
                    title: tab == 1
                        ? 'No completed trips yet'
                        : 'No cancelled trips',
                    message:
                        'Booked trips will appear here once online booking is available.',
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.plan});

  final TripPlan plan;

  @override
  Widget build(BuildContext context) {
    final date = plan.date;
    final when = date == null
        ? 'Date not set'
        : '${date.day} ${_month(date.month)} ${date.year}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: JsPalette.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: () => gpOpen(context, TripDetailsScreen(planId: plan.id)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: gpLine),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 7,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      tripImage(plan.image),
                      const Positioned(
                        top: 12,
                        left: 12,
                        child: LocalPlanBadge(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      gpTitle(plan.title, size: 19),
                      const SizedBox(height: 6),
                      gpText(
                        '$when · ${plan.people} '
                        '${plan.people == 1 ? 'person' : 'people'} · '
                        '${plan.items.length} '
                        '${plan.items.length == 1 ? 'service' : 'services'}',
                        color: gpSoft,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          gpText('Estimated total', color: gpSoft),
                          const Spacer(),
                          gpText(
                            'JOD ${plan.total}',
                            size: 16,
                            weight: FontWeight.bold,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small pill telling the user a plan is only saved locally.
class LocalPlanBadge extends StatelessWidget {
  const LocalPlanBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: JsPalette.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.phone_android, size: 12, color: gpInk),
          SizedBox(width: 4),
          Text(
            'Saved on device · not booked',
            style: TextStyle(
              fontSize: 10,
              color: gpInk,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Trip cover image, or a sand-toned placeholder when there is none.
Widget tripImage(String? path) {
  if (path == null) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [JsPalette.surfaceAlt, Color(0xFFD9B98F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(Icons.landscape_outlined, color: Colors.white, size: 42),
      ),
    );
  }
  return Image.asset(
    path,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => tripImage(null),
  );
}

String _month(int m) => const [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ][m - 1];

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.selected,
    required this.labels,
    required this.onChanged,
  });

  final int selected;
  final List<String> labels;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: JsPalette.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? JsPalette.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          i == selected ? FontWeight.w700 : FontWeight.w500,
                      color: i == selected ? gpInk : gpSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
      decoration: BoxDecoration(
        color: JsPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: gpLine),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: JsPalette.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: gpClay, size: 30),
          ),
          const SizedBox(height: 14),
          gpTitle(title, size: 18),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: gpSoft, height: 1.4),
          ),
          if (action != null && onAction != null) ...[
            const SizedBox(height: 18),
            gpButton(action!, onAction!),
          ],
        ],
      ),
    );
  }
}
