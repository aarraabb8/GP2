import 'package:flutter/widgets.dart';

import '../../../core/widgets/js_components.dart';

String? _text(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;
List<String> _list(Object? v) => [if (v is List) for (final s in v) if (_text(s) case final t?) t];

/// An approved guide, as returned by the server function `guide_profiles`.
/// Fields the guide has not filled in are null or empty and are not shown.
@immutable
class GuideProfile {
  const GuideProfile({
    required this.id,
    required this.name,
    this.photo,
    this.headlineEn,
    this.headlineAr,
    this.bioEn,
    this.bioAr,
    this.languages = const [],
    this.specialities = const [],
    this.regions = const [],
    this.yearsExperience,
    this.pricePerDayFils,
    this.offersFood = false,
    this.offersTransport = false,
    this.averageRating = 0,
    this.reviewCount = 0,
    this.isTopGuide = false,
    this.licenceVerified = false,
    this.isSample = false,
    this.photos = const [],
  });

  final String id, name;
  final String? photo, headlineEn, headlineAr, bioEn, bioAr;
  final List<String> languages, specialities, regions, photos;
  final int? yearsExperience, pricePerDayFils;
  final bool offersFood, offersTransport, isTopGuide, licenceVerified, isSample;
  final double averageRating;
  final int reviewCount;

  /// A rating means something only once travellers have left reviews.
  bool get hasRating => reviewCount > 0;

  String? headline(BuildContext context) => _pick(context, headlineEn, headlineAr);
  String? bio(BuildContext context) => _pick(context, bioEn, bioAr);

  static String? _pick(BuildContext context, String? en, String? ar) {
    final s = context.tr(en ?? ar ?? '', ar ?? en ?? '');
    return s.isEmpty ? null : s;
  }

  factory GuideProfile.fromJson(Map<String, Object?> j) {
    final name = [_text(j['first_name']), _text(j['last_name'])].whereType<String>().join(' ');
    return GuideProfile(
      id: j['id']! as String,
      name: name.isEmpty ? 'Guide' : name,
      photo: _text(j['profile_photo']),
      headlineEn: _text(j['headline_en']),
      headlineAr: _text(j['headline_ar']),
      bioEn: _text(j['bio']),
      bioAr: _text(j['bio_ar']),
      languages: _list(j['languages']),
      specialities: _list(j['specialities']),
      regions: _list(j['regions']),
      yearsExperience: (j['years_experience'] as num?)?.toInt(),
      pricePerDayFils: (j['price_per_day_fils'] as num?)?.toInt(),
      offersFood: j['offers_food'] == true,
      offersTransport: j['offers_transport'] == true,
      averageRating: ((j['average_rating'] as num?) ?? 0).toDouble(),
      reviewCount: ((j['review_count'] as num?) ?? 0).toInt(),
      isTopGuide: j['top_guide_status'] == true,
      licenceVerified: j['licence_verified'] == true,
      isSample: j['is_sample'] == true,
      photos: [
        if (j['photos'] case final List<Object?> list)
          for (final p in list)
            if (p case {'url': final String url}) url,
      ],
    );
  }
}

/// One traveller's rating of a guide. The server does not reveal who wrote it.
@immutable
class GuideReview {
  const GuideReview({required this.rating, required this.createdAt, this.comment});
  final int rating;
  final DateTime createdAt;
  final String? comment;

  factory GuideReview.fromJson(Map<String, Object?> j) => GuideReview(
        rating: (j['guide_rating']! as num).toInt(),
        createdAt: DateTime.parse(j['created_at']! as String).toLocal(),
        comment: _text(j['guide_comment']),
      );
}
