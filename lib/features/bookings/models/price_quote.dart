import 'package:flutter/foundation.dart';

import '../booking_config.dart';
import 'money.dart';

enum ServiceKind { transport, food }

/// An optional service a traveller may add (transport, food). The price is
/// set by the provider; `null` means the provider has not priced it yet.
@immutable
class OptionalService {
  const OptionalService({
    required this.id,
    required this.kind,
    required this.titleEn,
    required this.titleAr,
    this.detailEn = '',
    this.detailAr = '',
    this.price,
    this.perPerson = false,
  });

  final String id;
  final ServiceKind kind;
  final String titleEn, titleAr, detailEn, detailAr;
  final Jod? price;
  final bool perPerson;

  factory OptionalService.fromJson(Map<String, Object?> j) => OptionalService(
        id: j['id'] as String,
        kind: (j['kind'] as String?) == 'food' ? ServiceKind.food : ServiceKind.transport,
        titleEn: j['title_en'] as String? ?? '',
        titleAr: j['title_ar'] as String? ?? (j['title_en'] as String? ?? ''),
        detailEn: j['detail_en'] as String? ?? '',
        detailAr: j['detail_ar'] as String? ?? '',
        price: j['price_fils'] == null ? null : Jod.fils((j['price_fils'] as num).toInt()),
        perPerson: j['per_person'] as bool? ?? false,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind.name,
        'title_en': titleEn,
        'title_ar': titleAr,
        'detail_en': detailEn,
        'detail_ar': detailAr,
        'price_fils': price?.fils,
        'per_person': perPerson,
      };
}

/// One line of a price breakdown.
@immutable
class PriceLine {
  const PriceLine({required this.labelEn, required this.labelAr, this.amount, this.note});
  final String labelEn, labelAr;

  /// Null when the provider has not set a price.
  final Jod? amount;
  final String? note;
}

/// A price breakdown. [total] adds every priced line; [isComplete] is false
/// when a selected service has no price yet or the fee unit is undecided,
/// and the UI then shows the total as "from".
@immutable
class PriceQuote {
  const PriceQuote({required this.lines, required this.total, required this.isComplete});

  final List<PriceLine> lines;
  final Jod total;
  final bool isComplete;

  /// Group trip: [seats] × the guide's seat price, plus selected services.
  factory PriceQuote.groupTrip({
    required Jod pricePerSeat,
    required int seats,
    required List<OptionalService> selected,
  }) {
    assert(seats > 0);
    final lines = <PriceLine>[
      PriceLine(
        labelEn: 'Seats · $seats × ${pricePerSeat.label()}',
        labelAr: 'المقاعد · $seats × ${pricePerSeat.label(arabic: true)}',
        amount: pricePerSeat * seats,
      ),
      ..._serviceLines(selected, seats),
    ];
    return _sum(lines, extraIncomplete: false);
  }

  /// Private guide: the guide's fee (at least the configured minimum) plus
  /// selected services. When the fee unit is undecided the fee is shown
  /// once and the quote is incomplete.
  factory PriceQuote.privateGuide({
    required Jod guideFee,
    required int participants,
    required List<OptionalService> selected,
    required BookingConfig config,
  }) {
    assert(participants > 0);
    final fee = guideFee < config.minimumGuideFee ? config.minimumGuideFee : guideFee;
    final unit = config.guideFeeUnit;
    final PriceLine feeLine;
    switch (unit) {
      case GuideFeeUnit.perPerson:
        feeLine = PriceLine(
          labelEn: 'Guide fee · $participants × ${fee.label()}',
          labelAr: 'أجرة المرشد · $participants × ${fee.label(arabic: true)}',
          amount: fee * participants,
        );
      case GuideFeeUnit.perGroup:
        feeLine = PriceLine(labelEn: 'Guide fee · per group', labelAr: 'أجرة المرشد · للمجموعة', amount: fee);
      case null:
        feeLine = PriceLine(
          labelEn: 'Guide fee',
          labelAr: 'أجرة المرشد',
          amount: fee,
          note: 'unit_tbc',
        );
    }
    return _sum([feeLine, ..._serviceLines(selected, participants)], extraIncomplete: unit == null);
  }

  static List<PriceLine> _serviceLines(List<OptionalService> selected, int people) => [
        for (final s in selected)
          PriceLine(
            labelEn: s.titleEn,
            labelAr: s.titleAr,
            amount: s.price == null ? null : (s.perPerson ? s.price! * people : s.price!),
            note: s.price == null ? 'provider_price' : null,
          ),
      ];

  static PriceQuote _sum(List<PriceLine> lines, {required bool extraIncomplete}) {
    var total = Jod.zero;
    var complete = !extraIncomplete;
    for (final l in lines) {
      if (l.amount == null) {
        complete = false;
      } else {
        total += l.amount!;
      }
    }
    return PriceQuote(lines: lines, total: total, isComplete: complete);
  }
}
