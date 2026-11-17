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
  final plan = await TripPlanStore.instance.addItem(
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
    image: place.image,
  );
  navigator.push(
    MaterialPageRoute<void>(builder: (_) => TripDetailsScreen(planId: plan.id)),
  );
}
