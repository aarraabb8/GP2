import 'package:flutter/material.dart';

import '../../../core/widgets/js_components.dart';
import 'discover_item.dart';

/// Photo of a real destination. The licence requires the credit to be shown.
@immutable
class DestinationPhoto {
  const DestinationPhoto({required this.url, this.captionEn, this.captionAr, this.author, this.license, this.sourceUrl});
  final String url;
  final String? captionEn, captionAr, author, license, sourceUrl;

  String? get credit {
    final parts = [author, license].whereType<String>().where((s) => s.trim().isNotEmpty);
    return parts.isEmpty ? null : parts.join(', ');
  }
}

/// One ticket price. [fils] is null when the price is not known.
@immutable
class TicketPrice {
  const TicketPrice({required this.audienceEn, required this.audienceAr, this.fils, this.noteEn});
  final String audienceEn, audienceAr;
  final int? fils;
  final String? noteEn;
}

@immutable
class DestinationActivity {
  const DestinationActivity({
    required this.nameEn,
    required this.nameAr,
    this.descriptionEn = '',
    this.descriptionAr = '',
    this.minutes,
    this.difficulty,
    this.priceFils,
    this.priceNoteEn,
  });
  final String nameEn, nameAr, descriptionEn, descriptionAr;
  final int? minutes, priceFils;
  final Difficulty? difficulty;
  final String? priceNoteEn;
}

/// Opening hours of one season, as stored ("06:00", "18:00").
typedef OpeningHours = ({String season, String open, String close});

/// A real place from the `destinations` table.
///
/// It carries no demo figures: [demoRating] is 0 and never shown, because the
/// server has no traveller reviews of places yet.
class LiveDestination extends DiscoverItem {
  const LiveDestination({
    required super.id,
    required super.nameEn,
    required super.nameAr,
    required super.type,
    required super.areaEn,
    required super.areaAr,
    required super.governorate,
    required super.descriptionEn,
    required super.descriptionAr,
    super.difficulty,
    super.photo,
    this.summaryEn = '',
    this.summaryAr = '',
    this.durationEn,
    this.durationAr,
    this.bestTimeEn,
    this.bestTimeAr,
    this.tipsEn = const [],
    this.tipsAr = const [],
    this.openingHours = const [],
    this.tickets = const [],
    this.pricesConfirmed = false,
    this.pricesCheckedOn,
    this.pricesSource,
    this.photos = const [],
    this.activities = const [],
    this.latitude,
    this.longitude,
    this.isSample = false,
    this.serverId,
  }) : super(demoRating: 0, hours: 0);

  /// `destinations.id`. The app's own [id] is the slug.
  final String? serverId;

  final String summaryEn, summaryAr;
  final String? durationEn, durationAr, bestTimeEn, bestTimeAr;
  final List<String> tipsEn, tipsAr;
  final List<OpeningHours> openingHours;
  final List<TicketPrice> tickets;

  /// False: show "check before you go" next to prices.
  final bool pricesConfirmed;
  final DateTime? pricesCheckedOn;
  final String? pricesSource;
  final List<DestinationPhoto> photos;
  final List<DestinationActivity> activities;
  final double? latitude, longitude;

  /// The server marks made-up rows; they keep a demo label.
  final bool isSample;

  @override
  bool get isDemo => isSample;
  @override
  String get rating => '';
  @override
  String durationOf(BuildContext context) => context.tr(durationEn ?? '', durationAr ?? durationEn ?? '');
  String summaryOf(BuildContext context) => context.tr(summaryEn, summaryAr.isEmpty ? summaryEn : summaryAr);

  /// Reads one row of `destinations` with its photos and activities. Returns
  /// null for a row the app can't show. [replaces] is the bundled record of
  /// the same place: its category and town are kept.
  static LiveDestination? fromRow(Map<String, Object?> row, {DiscoverItem? replaces}) {
    final slug = _text(row['slug']), title = _text(row['title']);
    if (slug == null || title == null) return null;
    final region = _text(row['region']) ?? '';
    final gov = replaces?.governorate ?? governorateOf(region);
    if (gov == null) return null;
    final photos = _rows(row['destination_photos'])..sort(_bySortOrder);
    final activities = _rows(row['destination_activities'])..sort(_bySortOrder);
    final photoList = [
      for (final p in photos)
        if (_text(p['url']) case final url?)
          DestinationPhoto(
            url: url,
            captionEn: _text(p['caption_en']),
            captionAr: _text(p['caption_ar']),
            author: _text(p['author']),
            license: _text(p['license']),
            sourceUrl: _text(p['source_url']),
          ),
    ];
    final description = _text(row['description']) ?? '';
    return LiveDestination(
      id: slug,
      nameEn: title,
      nameAr: _text(row['title_ar']) ?? title,
      type: replaces?.type ?? categoryOf(_text(row['activity_type'])),
      areaEn: replaces?.areaEn ?? gov.nameEn,
      areaAr: replaces?.areaAr ?? gov.nameAr,
      governorate: gov,
      descriptionEn: description,
      descriptionAr: _text(row['description_ar']) ?? description,
      difficulty: difficultyOf(row['difficulty_level']),
      photo: photoList.isEmpty ? (replaces?.image ?? '') : photoList.first.url,
      summaryEn: _text(row['summary_en']) ?? '',
      summaryAr: _text(row['summary_ar']) ?? '',
      durationEn: _text(row['visit_duration_en']),
      durationAr: _text(row['visit_duration_ar']),
      bestTimeEn: _text(row['best_time_en']),
      bestTimeAr: _text(row['best_time_ar']),
      tipsEn: _strings(row['tips_en']),
      tipsAr: _strings(row['tips_ar']),
      openingHours: [
        if (row['opening_hours'] case final Map<Object?, Object?> hours)
          for (final e in hours.entries)
            if (e.value case {'open': final String open, 'close': final String close})
              (season: '${e.key}', open: open, close: close),
      ],
      tickets: [
        for (final t in _rows(row['ticket_prices']))
          if (_text(t['audience_en']) case final audience?)
            TicketPrice(
              audienceEn: audience,
              audienceAr: _text(t['audience_ar']) ?? audience,
              fils: (t['price_fils'] as num?)?.toInt(),
              noteEn: _text(t['note_en']),
            ),
      ],
      pricesConfirmed: row['prices_confirmed'] == true,
      pricesCheckedOn: DateTime.tryParse('${row['prices_checked_on']}'),
      pricesSource: _text(row['prices_source']),
      photos: photoList,
      activities: [
        for (final a in activities)
          if (_text(a['name_en']) case final name?)
            DestinationActivity(
              nameEn: name,
              nameAr: _text(a['name_ar']) ?? name,
              descriptionEn: _text(a['description_en']) ?? '',
              descriptionAr: _text(a['description_ar']) ?? _text(a['description_en']) ?? '',
              minutes: (a['duration_minutes'] as num?)?.toInt(),
              difficulty: difficultyOf(a['difficulty']),
              priceFils: (a['price_fils'] as num?)?.toInt(),
              priceNoteEn: _text(a['price_note_en']),
            ),
      ],
      latitude: (row['latitude'] as num?)?.toDouble(),
      longitude: (row['longitude'] as num?)?.toDouble(),
      isSample: row['is_sample'] == true,
      serverId: _text(row['id']),
    );
  }

  static DiscoverCategory categoryOf(String? activityType) => switch (activityType) {
        'hiking' => DiscoverCategory.hiking,
        'sightseeing' => DiscoverCategory.historical,
        'adventure' => DiscoverCategory.adventure,
        'camping' => DiscoverCategory.camping,
        'cultural' || 'culture' => DiscoverCategory.cultural,
        'religious' => DiscoverCategory.religious,
        'local' => DiscoverCategory.local,
        _ => DiscoverCategory.nature,
      };

  static Governorate? governorateOf(String region) {
    String plain(String s) => s.toLowerCase().replaceAll(RegExp("['’‘]"), '').trim();
    for (final g in Governorate.values) {
      if (plain(g.nameEn) == plain(region)) return g;
    }
    return null;
  }

  static Difficulty? difficultyOf(Object? name) {
    for (final d in Difficulty.values) {
      if (d.name == name) return d;
    }
    return null;
  }

  static String? _text(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;
  static List<String> _strings(Object? v) => [if (v is List) for (final s in v) if (_text(s) case final t?) t];
  static List<Map<String, Object?>> _rows(Object? v) =>
      [if (v is List) for (final m in v) if (m is Map) Map<String, Object?>.from(m)];
  static int _bySortOrder(Map<String, Object?> a, Map<String, Object?> b) =>
      ((a['sort_order'] as num?) ?? 0).compareTo((b['sort_order'] as num?) ?? 0);
}

/// Puts [rows] from the server in front of the [bundled] records. A place that
/// exists in both appears once, with the server's version. Bundled demo
/// records are dropped: next to real places their sample figures mislead.
List<DiscoverItem> mergeDestinations(List<DiscoverItem> bundled, List<Map<String, Object?>> rows) {
  final byId = {for (final i in bundled) i.id: i};
  final live = [
    for (final r in rows)
      if (LiveDestination.fromRow(r, replaces: byId[r['slug']]) case final d?) d,
  ];
  final ids = {for (final d in live) d.id};
  return [...live, for (final i in bundled) if (!ids.contains(i.id) && !i.isDemo) i];
}
