import 'package:flutter/material.dart';

import '../../core/theme/js_colors.dart';
import '../../core/widgets/js_components.dart';
import '../../core/widgets/v5_kit.dart';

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
  // Text for later use, read while the context is still mounted.
  final newPlanTitle = context.tr('My Jordan trip', 'رحلتي في الأردن');
  final rtl = context.isRtl;
  String added(String planTitle) {
    final shown = planTitle == 'My Jordan trip' ? newPlanTitle : planTitle;
    return rtl
        ? 'أُضيف $title إلى «$shown» · محفوظ على هذا الجهاز'
        : '$title added to "$shown" · saved on this device';
  }
  final viewTrip = context.tr('View trip', 'عرض الرحلة');
  final store = TripPlanStore.instance;
  await store.ensureLoaded();
  // Several plans and none opened yet: ask which trip this belongs to
  // instead of silently adding it to the newest one.
  if (store.plans.length > 1 && !store.hasChosenPlan) {
    if (!context.mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(ctx.tr('Add "$title" to which trip?', 'إلى أي رحلة تريد إضافة «$title»؟'), style: Theme.of(ctx).textTheme.titleMedium),
          ),
          for (final p in store.plans)
            ListTile(
              leading: const Icon(Icons.map_outlined),
              title: Text(planTitle(ctx, p.title)),
              subtitle: Text(ctx.tr('${p.items.length} ${p.items.length == 1 ? 'service' : 'services'} · saved on this device',
                  '${arCount(p.items.length, one: 'خدمة واحدة', two: 'خدمتان', few: 'خدمات', many: 'خدمة')} · محفوظة على هذا الجهاز')),
              onTap: () => Navigator.pop(ctx, p.id),
            ),
          ListTile(
            leading: const Icon(Icons.add),
            title: Text(ctx.tr('New trip plan', 'خطة رحلة جديدة')),
            onTap: () => Navigator.pop(ctx, '__new__'),
          ),
        ]),
      ),
    );
    if (choice == null) return; // dismissed: nothing added
    if (choice == '__new__') {
      await store.createPlan(title: newPlanTitle);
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
        content: Text(added(plan.title)),
        action: SnackBarAction(
          label: viewTrip,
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

/// A trip plan's title in the app language. The default title the app
/// gives a new plan is translated; titles the traveller typed are shown as
/// they are.
String planTitle(BuildContext context, String title) =>
    title == 'My Jordan trip' ? context.tr(title, 'رحلتي في الأردن') : title;
