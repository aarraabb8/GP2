import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../mission_config.dart';
import '../models/discovery_point.dart';

/// Great-circle distance in metres (haversine, mean Earth radius).
/// The server uses the same formula in `submit_discovery_visit()`.
double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a.toDouble()));
}

/// One location reading, taken on request (never in the background).
@immutable
class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.timestamp,
    this.isMocked = false,
  });

  final double latitude, longitude, accuracyMeters;
  final DateTime timestamp;
  final bool isMocked;
}

/// Result of checking a fix against a discovery point.
sealed class LocationCheck {
  const LocationCheck(this.distanceMeters, this.accuracyMeters);
  final double distanceMeters, accuracyMeters;
}

/// Close enough and accurate enough: capture may proceed.
final class InRange extends LocationCheck {
  const InRange(super.distance, super.accuracy);
}

/// Accurate fix, but outside the visit radius.
final class TooFar extends LocationCheck {
  const TooFar(super.distance, super.accuracy);
}

/// The fix is not accurate enough to decide (checked before distance).
final class WeakSignal extends LocationCheck {
  const WeakSignal(super.distance, super.accuracy);
}

/// The fix is too old to be used as capture evidence.
final class StaleFix extends LocationCheck {
  const StaleFix(super.distance, super.accuracy);
}

/// Pure validation used by the map, the point sheet and the camera.
///
/// This is guidance only. GPS alone is not proof of a visit: the server
/// re-checks distance and accuracy and adds its own signals (upload time,
/// clock skew, mock-location flag, impossible travel, duplicates).
class LocationValidator {
  const LocationValidator([this.config = MissionConfig.standard]);

  final MissionConfig config;

  LocationCheck check(LocationFix fix, DiscoveryPoint point, {DateTime? now}) {
    final d = distanceMeters(fix.latitude, fix.longitude, point.latitude, point.longitude);
    final age = (now ?? DateTime.now()).difference(fix.timestamp).abs();
    if (age > config.maxFixAge) return StaleFix(d, fix.accuracyMeters);
    if (fix.accuracyMeters > config.maxAccuracyMeters) return WeakSignal(d, fix.accuracyMeters);
    if (d > config.visitRadiusMeters) return TooFar(d, fix.accuracyMeters);
    return InRange(d, fix.accuracyMeters);
  }
}

/// "38 m" / "2.4 km".
String formatDistance(double meters, {bool arabic = false}) {
  if (meters < 1000) return arabic ? '${meters.round()} م' : '${meters.round()} m';
  final km = (meters / 1000).toStringAsFixed(meters < 10000 ? 1 : 0);
  return arabic ? '$km كم' : '$km km';
}
