import 'package:flutter/foundation.dart';

import '../../core/data/backend.dart';

/// What the signed-in account may do in the provider workspace, as the
/// server has it. Approval is decided by an admin, never by the app.
enum ProviderAccess {
  /// Never applied.
  none,

  /// Applied as a guide and waiting for an admin.
  guidePending,
  guideApproved,
  guideRejected,
  guideSuspended,

  /// Transport or food provider.
  partnerPending,
  partnerRejected,
  partnerSuspended,
  foodApproved,
  transportApproved,
}

abstract interface class ProviderAccessSource {
  Future<ProviderAccess> load();
}

class SupabaseProviderAccessSource implements ProviderAccessSource {
  const SupabaseProviderAccessSource();

  @override
  Future<ProviderAccess> load() => Backend.asUser((db) async {
        final uid = db.auth.currentUser!.id;
        final guide = await db.from('guides').select('approval_status').eq('id', uid).maybeSingle();
        if (guide != null) {
          return switch (guide['approval_status']) {
            'approved' => ProviderAccess.guideApproved,
            'rejected' => ProviderAccess.guideRejected,
            'suspended' => ProviderAccess.guideSuspended,
            _ => ProviderAccess.guidePending,
          };
        }
        final partner = await db.from('service_providers').select('provider_type, approval_status').eq('id', uid).maybeSingle();
        if (partner == null) return ProviderAccess.none;
        return switch (partner['approval_status']) {
          'approved' => partner['provider_type'] == 'food' ? ProviderAccess.foodApproved : ProviderAccess.transportApproved,
          'rejected' => ProviderAccess.partnerRejected,
          'suspended' => ProviderAccess.partnerSuspended,
          _ => ProviderAccess.partnerPending,
        };
      });
}

abstract final class ProviderAccessDesk {
  @visibleForTesting
  static ProviderAccessSource? debugSource;

  /// Null for guests and the demo: their workspace has its own notices.
  static ProviderAccessSource? get source =>
      debugSource ?? (Backend.isSignedIn ? const SupabaseProviderAccessSource() : null);
}
