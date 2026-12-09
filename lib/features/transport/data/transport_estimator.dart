import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../food/data/restaurant_catalog.dart' show JordanTown;

/// Transport cost ESTIMATES between Jordanian towns.
///
/// Nothing here is a live quote or a booking. Every figure is either a
/// published tariff applied to an estimated distance, or a fare published by
/// the operator/a travel source, and each result says which. Researched on
/// [TransportEstimator.checkedOn].
enum TransportMode { taxiMeter, rideHailing, jettBus, privateDriver, rentalCar }

enum EstimateBasis {
  /// Official tariff × estimated distance.
  tariffCalculation,

  /// Fare stated by a source for this exact route.
  publishedFare,

  /// A range quoted by a travel source for this route.
  sourceRange,

  /// No verified figure for this route.
  notVerified,
}

@immutable
class TransportSource {
  const TransportSource(this.title, this.url);
  final String title, url;
}

@immutable
class TransportEstimate {
  const TransportEstimate({
    required this.mode,
    required this.basis,
    this.minJod,
    this.maxJod,
    required this.noteEn,
    required this.noteAr,
    required this.sources,
  });

  final TransportMode mode;
  final EstimateBasis basis;
  final double? minJod, maxJod;
  final String noteEn, noteAr;
  final List<TransportSource> sources;

  bool get hasPrice => minJod != null;
}

abstract final class TransportEstimator {
  static const checkedOn = '2026-12-01';

  /// Straight-line distance is multiplied by this to approximate road
  /// distance. An assumption, not a measured value.
  static const roadFactor = 1.3;

  // Licensed-taxi meter tariff in JOD (LTRC tariff as reported, 2026).
  static const dayBase = 0.39, dayPerKm = 0.28;
  static const nightBase = 0.40, nightPerKm = 0.33;

  /// Ride-hailing apps are reported to price at about the meter × 1.2.
  static const rideHailingFactor = 1.2;

  static const ltrc = TransportSource('Land Transport Regulatory Commission (taxi tariff)', 'https://www.ltrc.gov.jo');
  static const petraAuthority = TransportSource('Petra Development & Tourism Region Authority — getting here', 'https://www.visitpetra.jo');
  static const jett = TransportSource('JETT — Jordan Express Tourist Transport', 'https://www.jett.com.jo');
  static const wego = TransportSource('Wego travel guide — Amman to Petra options', 'https://www.wego.com');

  static double straightKm(JordanTown a, JordanTown b) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(b.lat - a.lat), dLng = rad(b.lng - a.lng);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.lat)) * math.cos(rad(b.lat)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(h));
  }

  static double roadKm(JordanTown a, JordanTown b) => straightKm(a, b) * roadFactor;

  static double meterFare(double km, {required bool night}) =>
      night ? nightBase + nightPerKm * km : dayBase + dayPerKm * km;

  static bool _pair(JordanTown a, JordanTown b, JordanTown x, JordanTown y) =>
      (a == x && b == y) || (a == y && b == x);

  static List<TransportEstimate> estimate(JordanTown from, JordanTown to, {bool night = false}) {
    if (from == to) return const [];
    final km = roadKm(from, to);
    final meter = meterFare(km, night: night);
    // ±15 % band for the distance assumption.
    double lo(double v) => (v * 0.85 * 2).roundToDouble() / 2;
    double hi(double v) => (v * 1.15 * 2).roundToDouble() / 2;

    final out = <TransportEstimate>[
      TransportEstimate(
        mode: TransportMode.taxiMeter,
        basis: EstimateBasis.tariffCalculation,
        minJod: lo(meter),
        maxJod: hi(meter),
        noteEn: 'Meter tariff (${night ? 'night' : 'day'}) × about ${km.round()} km. Long-distance drivers often agree a fixed price instead — agree before you ride.',
        noteAr: 'تعرفة العداد (${night ? 'ليلًا' : 'نهارًا'}) × حوالي ${km.round()} كم. سائقو المسافات الطويلة يتفقون غالبًا على سعر ثابت — اتفق قبل الركوب.',
        sources: const [ltrc],
      ),
      TransportEstimate(
        mode: TransportMode.rideHailing,
        basis: EstimateBasis.tariffCalculation,
        minJod: lo(meter * rideHailingFactor),
        maxJod: hi(meter * rideHailingFactor),
        noteEn: 'About the meter × $rideHailingFactor. The app shows the real price before you confirm.',
        noteAr: 'حوالي العداد × $rideHailingFactor. التطبيق يعرض السعر الحقيقي قبل التأكيد.',
        sources: const [petraAuthority],
      ),
    ];

    // JETT: only fares we found published for the exact route.
    if (_pair(from, to, JordanTown.amman, JordanTown.wadiMusa)) {
      out.add(const TransportEstimate(
        mode: TransportMode.jettBus,
        basis: EstimateBasis.publishedFare,
        minJod: 10,
        maxJod: 10,
        noteEn: 'About 10 JOD one way. Reported schedule: leaves Amman (Abdali) 06:30, returns from Petra 17:00. Check and book with JETT.',
        noteAr: 'حوالي 10 دنانير للاتجاه الواحد. الموعد المذكور: من عمّان (العبدلي) 06:30، والعودة من البترا 17:00. تحقق واحجز من جت.',
        sources: [jett, petraAuthority, wego],
      ));
    } else if (_pair(from, to, JordanTown.aqaba, JordanTown.wadiMusa)) {
      out.add(const TransportEstimate(
        mode: TransportMode.jettBus,
        basis: EstimateBasis.publishedFare,
        minJod: 15,
        maxJod: 15,
        noteEn: 'About 15 JOD one way (reported). Check times and book with JETT.',
        noteAr: 'حوالي 15 دينارًا للاتجاه الواحد (كما ورد). تحقق من المواعيد واحجز من جت.',
        sources: [jett, wego],
      ));
    } else {
      out.add(const TransportEstimate(
        mode: TransportMode.jettBus,
        basis: EstimateBasis.notVerified,
        noteEn: 'We have not verified a JETT or public bus fare for this route. Check JETT or ask locally.',
        noteAr: 'لم نتحقق من سعر حافلة جت أو حافلة عامة لهذا الطريق. تحقق من جت أو اسأل محليًا.',
        sources: [jett],
      ));
    }

    if (_pair(from, to, JordanTown.amman, JordanTown.wadiMusa)) {
      out.add(const TransportEstimate(
        mode: TransportMode.privateDriver,
        basis: EstimateBasis.sourceRange,
        minJod: 70,
        maxJod: 100,
        noteEn: 'Private taxi/driver for the whole car, one way (travel-guide range).',
        noteAr: 'تاكسي أو سائق خاص للسيارة كاملة، اتجاه واحد (نطاق من دليل سفر).',
        sources: [wego],
      ));
    } else {
      out.add(const TransportEstimate(
        mode: TransportMode.privateDriver,
        basis: EstimateBasis.notVerified,
        noteEn: 'Private-driver prices for this route are not verified — ask your hotel for a quote.',
        noteAr: 'أسعار السائق الخاص لهذا الطريق غير متحقق منها — اطلب عرضًا من فندقك.',
        sources: [],
      ));
    }

    out.add(TransportEstimate(
      mode: TransportMode.rentalCar,
      basis: EstimateBasis.notVerified,
      noteEn: _pair(from, to, JordanTown.amman, JordanTown.wadiMusa)
          ? 'Rental day rates not verified. A travel guide puts fuel for Amman–Petra at about 25–30 JOD.'
          : 'Rental day rates and fuel cost not verified for this route.',
      noteAr: _pair(from, to, JordanTown.amman, JordanTown.wadiMusa)
          ? 'أسعار الإيجار اليومية غير متحقق منها. دليل سفر يقدّر الوقود بين عمّان والبترا بحوالي 25–30 دينارًا.'
          : 'أسعار الإيجار والوقود غير متحقق منها لهذا الطريق.',
      sources: _pair(from, to, JordanTown.amman, JordanTown.wadiMusa) ? const [wego] : const [],
    ));
    return out;
  }
}
