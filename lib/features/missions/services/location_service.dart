import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../mission_config.dart';
import 'geo.dart';

/// Whether a one-off location read is possible right now.
enum LocationAvailability { ready, serviceDisabled, denied, deniedForever }

/// Why a location read failed.
class LocationUnavailable implements Exception {
  const LocationUnavailable(this.availability, [this.message]);
  final LocationAvailability? availability;
  final String? message;
  @override
  String toString() => 'LocationUnavailable($availability, $message)';
}

/// One-shot, foreground location access for missions.
///
/// There is deliberately no stream or background API here: the feature reads
/// the position once when the traveller opens a point or presses the shutter.
abstract interface class LocationService {
  Future<LocationAvailability> availability();

  /// Shows the OS permission prompt ("while using the app") when allowed.
  Future<LocationAvailability> requestPermission();

  /// Reads the current position once. Throws [LocationUnavailable].
  Future<LocationFix> currentFix();

  Future<void> openAppSettings();
  Future<void> openLocationSettings();
}

class GeolocatorLocationService implements LocationService {
  GeolocatorLocationService([this.config = MissionConfig.standard]);

  final MissionConfig config;

  static LocationService instance = GeolocatorLocationService();

  @override
  Future<LocationAvailability> availability() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocationAvailability.serviceDisabled;
    return _map(await Geolocator.checkPermission());
  }

  @override
  Future<LocationAvailability> requestPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocationAvailability.serviceDisabled;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    return _map(p);
  }

  LocationAvailability _map(LocationPermission p) => switch (p) {
        LocationPermission.always || LocationPermission.whileInUse => LocationAvailability.ready,
        LocationPermission.deniedForever => LocationAvailability.deniedForever,
        _ => LocationAvailability.denied,
      };

  @override
  Future<LocationFix> currentFix() async {
    final a = await availability();
    if (a != LocationAvailability.ready) throw LocationUnavailable(a);
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: config.locationTimeout,
        ),
      );
      return LocationFix(
        latitude: p.latitude,
        longitude: p.longitude,
        accuracyMeters: p.accuracy,
        timestamp: p.timestamp,
        isMocked: p.isMocked,
      );
    } on TimeoutException {
      throw const LocationUnavailable(null, 'timeout');
    } on LocationServiceDisabledException {
      throw const LocationUnavailable(LocationAvailability.serviceDisabled);
    } on PermissionDeniedException {
      throw const LocationUnavailable(LocationAvailability.denied);
    } catch (e) {
      debugPrint('Location read failed: $e');
      throw LocationUnavailable(null, '$e');
    }
  }

  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}
