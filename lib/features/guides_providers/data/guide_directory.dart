import 'package:flutter/foundation.dart';

import '../../../core/data/backend.dart';
import '../../../core/demo/demo_mode.dart';
import '../models/guide_profile.dart';

/// Real guide profiles and their reviews.
abstract interface class GuideSource {
  Future<List<GuideProfile>> guides();
  Future<List<GuideReview>> reviews(String guideId);
}

class SupabaseGuideSource implements GuideSource {
  const SupabaseGuideSource();

  @override
  Future<List<GuideProfile>> guides() => Backend.read((db) async {
        final rows = await db.rpc('guide_profiles') as List;
        return [for (final r in rows) GuideProfile.fromJson(Map<String, Object?>.from(r as Map))];
      });

  @override
  Future<List<GuideReview>> reviews(String guideId) => Backend.read((db) async {
        final rows = await db
            .from('reviews')
            .select('guide_rating, guide_comment, created_at')
            .eq('guide_id', guideId)
            .not('guide_rating', 'is', null)
            .order('created_at', ascending: false)
            .limit(50);
        return [for (final r in rows) GuideReview.fromJson(r)];
      });
}

abstract final class GuideDirectory {
  @visibleForTesting
  static GuideSource? debugSource;

  /// Null while the sample guides are used: in demo mode, and when the app
  /// runs without a server.
  static GuideSource? get source =>
      debugSource ?? (DemoMode.isActive || Backend.publicClient == null ? null : const SupabaseGuideSource());
}
