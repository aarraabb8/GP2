import 'package:flutter/material.dart';

import '../discover/models/place_data.dart';
import 'data/trip_plan_store.dart';
import 'models/trip_plan.dart';
import 'screens/trip_details_screen.dart';

/// Adds a service to the active trip plan and confirms it with a snackbar
/// that links to the plan. Local only — this is not a booking.
Future<void> addToTripWithFeedback(
  BuildContext context, {
  required TripItemKind kind,
  required String title,
  required int pricePerPerson,
  String? detail,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final store = TripPlanStore.instance;
  await store.ensureLoaded();
  // Several plans and none opened yet: ask which trip this belongs to
  // instead of silently adding it to the newest one.
  if (store.plans.length > 1 && !store.hasChosenPlan) {
    if (!context.mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Add "$title" to which trip?', style: Theme.of(ctx).textTheme.titleMedium),
          ),
          for (final p in store.plans)
            ListTile(
              leading: const Icon(Icons.map_outlined),
              title: Text(p.title),
              subtitle: Text('${p.items.length} ${p.items.length == 1 ? 'service' : 'services'} · saved on this device'),
              onTap: () => Navigator.pop(ctx, p.id),
            ),
          ListTile(
            leading: const Icon(Icons.add),
            title: const Text('New trip plan'),
            onTap: () => Navigator.pop(ctx, '__new__'),
          ),
        ]),
      ),
    );
    if (choice == null) return; // dismissed: nothing added
    if (choice == '__new__') {
      await store.createPlan(title: 'My Jordan trip');
    } else {
      store.setActive(choice);
    }
  }
  final plan = await store.addItem(
    kind: kind,
    title: title,
    pricePerPerson: pricePerPerson,
    detail: detail,
  );
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('$title added to "${plan.title}" · saved on this device'),
        action: SnackBarAction(
          label: 'View trip',
          onPressed: () => navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => TripDetailsScreen(planId: plan.id),
            ),
          ),
        ),
      ),
    );
}

/// Starts a new trip plan for [place] and opens it.
Future<void> planTripForPlace(BuildContext context, PlaceData place) async {
  final navigator = Navigator.of(context);
  final plan = await TripPlanStore.instance.createPlan(
    title: place.name,
    region: place.region,
    image: place.image.isEmpty ? null : place.image,
  );
  navigator.push(
    MaterialPageRoute<void>(builder: (_) => TripDetailsScreen(planId: plan.id)),
  );
}
