import 'package:flutter/material.dart';

import '../../bookings/models/money.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;

/// Who can answer a request, and what a local person answers as.
enum LocalRole {
  guide('Guide', 'مرشد', Icons.explore_outlined),
  cook('Home cook · delivery', 'طبخ بيتي · توصيل', Icons.soup_kitchen_outlined),
  group('Local group', 'قروب محلي', Icons.groups_2_outlined);

  const LocalRole(this.nameEn, this.nameAr, this.icon);
  final String nameEn, nameAr;
  final IconData icon;
}

/// As the server stores it.
enum RequestStatus { open, confirmed, completed, cancelled, closed, removed }

enum OfferStatus {
  waiting,
  chosen,
  notChosen,
  declined,
  withdrawn;

  static OfferStatus parse(Object? v) => v == 'not_chosen' ? notChosen : values.byName(v! as String);
}

/// What one local person offers for a request, with a price for everyone.
@immutable
class ExperienceOffer {
  const ExperienceOffer({
    required this.id,
    this.providerId = '',
    required this.role,
    this.nameEn = '',
    String? nameAr,
    required this.bodyEn,
    String? bodyAr,
    required this.includedEn,
    String? includedAr,
    required this.starts,
    required this.hours,
    required this.price,
    this.status = OfferStatus.waiting,
    this.phone,
    this.place,
  })  : nameAr = nameAr ?? nameEn,
        bodyAr = bodyAr ?? bodyEn,
        includedAr = includedAr ?? includedEn;

  final String id, providerId, nameEn, nameAr, bodyEn, bodyAr, includedEn, includedAr;
  final LocalRole role;
  final DateTime starts;
  final int hours;

  /// For everyone together.
  final Jod price;
  final OfferStatus status;

  /// The number of the other person and the place, after the choice only.
  final String? phone, place;

  factory ExperienceOffer.fromJson(Map<String, Object?> j) => ExperienceOffer(
        id: j['id']! as String,
        providerId: j['provider_id'] as String? ?? '',
        role: LocalRole.values.byName(j['role']! as String),
        nameEn: j['name'] as String? ?? '',
        bodyEn: j['body']! as String,
        includedEn: j['included']! as String,
        starts: DateTime.parse(j['starts_at']! as String).toLocal(),
        hours: (j['hours']! as num).toInt(),
        price: Jod.fils((j['price_fils']! as num).toInt()),
        status: OfferStatus.parse(j['status']),
        phone: j['phone'] as String?,
        place: j['place'] as String?,
      );
}

/// "I would like to do this, here, on this day, for this much."
@immutable
class ExperienceRequest {
  const ExperienceRequest({
    required this.id,
    required this.bodyEn,
    String? bodyAr,
    this.audience,
    required this.town,
    required this.day,
    this.flexible = false,
    required this.people,
    required this.budget,
    required this.closes,
    this.status = RequestStatus.open,
    this.live = true,
    this.cancelledByLocal = false,
    this.note,
    this.offersCount = 0,
    this.reported = false,
    this.travellerEn = '',
    String? travellerAr,
    this.offers = const [],
    this.mine,
    this.sample = false,
  })  : bodyAr = bodyAr ?? bodyEn,
        travellerAr = travellerAr ?? travellerEn;

  final String id, bodyEn, bodyAr;

  /// Null: anyone local.
  final LocalRole? audience;
  final JordanTown town;
  final DateTime day, closes;
  final bool flexible;
  final int people;

  /// For everyone together.
  final Jod budget;
  final RequestStatus status;

  /// Open, and offers can still come or one can still be chosen.
  final bool live;
  final bool cancelledByLocal;
  final String? note;
  final int offersCount;
  final bool reported;

  /// First name of the traveller, for local people only.
  final String travellerEn, travellerAr;

  /// For the traveller: offers to choose from, or the one that was chosen.
  final List<ExperienceOffer> offers;

  /// For a local person: their own offer. On the board only its status is known.
  final ExperienceOffer? mine;
  final bool sample;

  ExperienceOffer? get chosen => offers.where((o) => o.status == OfferStatus.chosen).firstOrNull;
  bool get isActive => (status == RequestStatus.open && live) || status == RequestStatus.confirmed;

  factory ExperienceRequest.fromJson(Map<String, Object?> j) => ExperienceRequest(
        id: j['id']! as String,
        bodyEn: j['body']! as String,
        audience: j['audience'] == 'any' ? null : LocalRole.values.byName(j['audience']! as String),
        town: JordanTown.values.byName(j['town']! as String),
        day: DateTime.parse(j['day']! as String),
        flexible: j['flexible'] == true,
        people: (j['people']! as num).toInt(),
        budget: Jod.fils((j['budget_fils']! as num).toInt()),
        closes: DateTime.parse(j['closes_at']! as String).toLocal(),
        status: RequestStatus.values.byName(j['status']! as String),
        live: j['live'] == true,
        cancelledByLocal: j['cancelled_by'] == 'local',
        note: j['note'] as String?,
        offersCount: (j['offers_count'] as num? ?? 0).toInt(),
        reported: j['reported'] == true,
        travellerEn: j['name'] as String? ?? '',
        offers: [for (final o in (j['offers'] as List? ?? const [])) ExperienceOffer.fromJson(Map<String, Object?>.from(o as Map))],
        mine: j['offer'] == null ? null : ExperienceOffer.fromJson(Map<String, Object?>.from(j['offer']! as Map)),
      );
}

/// A request on the board, and whether the reader answered it already.
@immutable
class BoardEntry {
  const BoardEntry(this.request, {this.answered = false});
  final ExperienceRequest request;
  final bool answered;
}

DateTime _day(DateTime now, int plus) => DateTime(now.year, now.month, now.day + plus);

/// Shown only while the server does not have this service. Invented, and the
/// screens say so.
List<ExperienceRequest> sampleRequests(DateTime now) => [
      ExperienceRequest(
        id: 'sample-request',
        sample: true,
        bodyEn: 'A calm day around Ajloun with my parents. We want to see how local bread is baked and eat home food.',
        bodyAr: 'يوم هادي حوالين عجلون مع أهلي. بدنا نشوف كيف بينخبز خبز الطابون وناكل أكل بيتي.',
        town: JordanTown.ajloun,
        day: _day(now, 10),
        flexible: true,
        people: 4,
        budget: const Jod.dinars(80),
        closes: _day(now, 7).add(const Duration(hours: 18)),
        offersCount: 2,
        offers: [
          ExperienceOffer(
            id: 'sample-offer-cook',
            role: LocalRole.cook,
            nameEn: 'Sample cook',
            nameAr: 'طبخ تجريبي',
            bodyEn: 'Maqluba, taboon bread and salads for four, delivered to you.',
            bodyAr: 'مقلوبة وخبز طابون وسلطات لأربعة، بتوصلكم لعندكم.',
            includedEn: 'Food and delivery',
            includedAr: 'الأكل والتوصيل',
            starts: _day(now, 10).add(const Duration(hours: 13)),
            hours: 1,
            price: const Jod.dinars(32),
          ),
          ExperienceOffer(
            id: 'sample-offer-guide',
            role: LocalRole.guide,
            nameEn: 'Sample guide',
            nameAr: 'مرشد تجريبي',
            bodyEn: 'A quiet farm road, a stop at a taboon oven, and lunch. About 20 minutes of walking in all.',
            bodyAr: 'طريق هادي بين المزارع، وقفة عند فرن طابون، وغدا. المشي كله حوالي 20 دقيقة.',
            includedEn: 'Guide, bread stop, lunch',
            includedAr: 'المرشد، وقفة الخبز، الغدا',
            starts: _day(now, 11).add(const Duration(hours: 10)),
            hours: 5,
            price: const Jod.dinars(90),
          ),
        ],
      ),
    ];

List<BoardEntry> sampleBoard(DateTime now) => [
      BoardEntry(ExperienceRequest(
        id: 'sample-board-1',
        sample: true,
        travellerEn: 'Sample traveller',
        travellerAr: 'سائح تجريبي',
        bodyEn: 'A calm day around Ajloun with my parents. We want to see how local bread is baked and eat home food.',
        bodyAr: 'يوم هادي حوالين عجلون مع أهلي. بدنا نشوف كيف بينخبز خبز الطابون وناكل أكل بيتي.',
        town: JordanTown.ajloun,
        day: _day(now, 10),
        flexible: true,
        people: 4,
        budget: const Jod.dinars(80),
        closes: _day(now, 7).add(const Duration(hours: 18)),
        offersCount: 2,
      )),
      BoardEntry(ExperienceRequest(
        id: 'sample-board-2',
        sample: true,
        travellerEn: 'Sample traveller',
        travellerAr: 'سائح تجريبي',
        bodyEn: 'Make a small mosaic with someone who does it for a living.',
        bodyAr: 'نعمل فسيفساء صغيرة مع حدا هاي شغلته.',
        town: JordanTown.madaba,
        day: _day(now, 14),
        people: 2,
        budget: const Jod.dinars(40),
        closes: _day(now, 7).add(const Duration(hours: 18)),
      )),
    ];
