import 'package:flutter/foundation.dart';

import '../../../core/data/live_service.dart';
import '../../bookings/models/money.dart';

enum ImpactKind { trip, food, ride, activity }

/// One finished thing the traveller did with a local person or group.
class ImpactItem {
  const ImpactItem({
    required this.kind,
    required this.localId,
    required this.who,
    required this.titleEn,
    required this.titleAr,
    required this.at,
    required this.amount,
    required this.exact,
  });
  final ImpactKind kind;
  final String localId, who, titleEn, titleAr;
  final DateTime at;
  final Jod amount;

  /// False when part of the price was still open at booking time.
  final bool exact;

  factory ImpactItem.fromJson(Map<String, Object?> j) => ImpactItem(
        kind: ImpactKind.values.byName(j['kind']! as String),
        localId: j['local'] as String? ?? j['ref']! as String,
        who: j['who'] as String? ?? '',
        titleEn: j['title_en'] as String? ?? '',
        titleAr: j['title_ar'] as String? ?? j['title_en'] as String? ?? '',
        at: jsonTime(j['at']),
        amount: Jod.fils((j['amount_fils'] as num? ?? 0).toInt()),
        exact: j['exact'] as bool? ?? true,
      );
}

/// Everything done with one local person or group.
class LocalPerson {
  const LocalPerson(this.items);
  final List<ImpactItem> items;
  String get name => items.first.who;
  Jod get amount => items.fold(const Jod.fils(0), (s, i) => s + i.amount);
  bool get exact => items.every((i) => i.exact);
}

/// What the traveller's finished bookings were worth to local people. The
/// server works it out; the amounts are booking prices, not payments.
class ImpactStore extends ChangeNotifier with LiveService {
  ImpactStore._();
  static final instance = ImpactStore._();

  List<ImpactItem> _items = const [];
  List<ImpactItem> get items => live && isOwner ? _items : const [];

  /// Largest amount first.
  List<LocalPerson> get people {
    final by = <String, List<ImpactItem>>{};
    for (final i in items) {
      (by[i.localId] ??= []).add(i);
    }
    return [for (final l in by.values) LocalPerson(l)]..sort((a, b) => b.amount.fils.compareTo(a.amount.fils));
  }

  Jod get total => items.fold(const Jod.fils(0), (s, i) => s + i.amount);
  bool get exact => items.every((i) => i.exact);

  Future<void> ensureLoaded() => ServerCalls.source == null || !signedIn ? Future.value() : loadLive(_read, fresh: true);

  Future<void> _read() async {
    _items = [for (final r in jsonRows(await callServer('my_impact'))) ImpactItem.fromJson(r)];
  }

  @visibleForTesting
  void clear() {
    forgetLive();
    _items = const [];
  }
}
