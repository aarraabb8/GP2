import 'package:flutter/material.dart';

import '../../../core/widgets/js_components.dart';

/// Figma "Mission/Type Chip".
enum MissionType { scenic, heritage, nature, hidden }

extension MissionTypeLabel on MissionType {
  String label(BuildContext context) => switch (this) {
        MissionType.scenic => context.tr('Scenic Capture', 'لقطة مشهد'),
        MissionType.heritage => context.tr('Heritage Discovery', 'اكتشاف تراثي'),
        MissionType.nature => context.tr('Nature Explorer', 'مستكشف الطبيعة'),
        MissionType.hidden => context.tr('Hidden Discovery', 'اكتشاف خفي'),
      };

  IconData get icon => switch (this) {
        MissionType.scenic => Icons.photo_camera_outlined,
        MissionType.heritage => Icons.account_balance_outlined,
        MissionType.nature => Icons.park_outlined,
        MissionType.hidden => Icons.explore_outlined,
      };
}

/// A place where a photo mission can be completed. Each point awards exactly
/// one existing passport stamp ([stampId]); there is no separate passport.
@immutable
class DiscoveryPoint {
  const DiscoveryPoint({
    required this.id,
    required this.regionId,
    required this.stampId,
    required this.nameEn,
    required this.nameAr,
    required this.placeEn,
    required this.placeAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.promptEn,
    required this.promptAr,
    required this.mapLabelEn,
    required this.mapLabelAr,
    required this.latitude,
    required this.longitude,
    required this.type,
  });

  final String id, regionId, stampId;
  final String nameEn, nameAr;

  /// Sub-title under the name, e.g. "Petra · Al-Khazneh".
  final String placeEn, placeAr;
  final String descriptionEn, descriptionAr;

  /// Framing hint shown in the camera.
  final String promptEn, promptAr;

  /// Short label drawn on the map.
  final String mapLabelEn, mapLabelAr;

  /// Approximate public coordinates. The server copy in
  /// `public.discovery_points` is authoritative for verification.
  final double latitude, longitude;
  final MissionType type;

  String name(BuildContext context) => context.tr(nameEn, nameAr);
  String place(BuildContext context) => context.tr(placeEn, placeAr);
  String description(BuildContext context) => context.tr(descriptionEn, descriptionAr);
  String prompt(BuildContext context) => context.tr(promptEn, promptAr);
  String mapLabel(BuildContext context) => context.tr(mapLabelEn, mapLabelAr);
}
