/// What a trip-plan line is for.
enum TripItemKind { guide, transport, food, package, activity }

/// One service added to a trip plan. Prices are per person, in JOD.
class TripItem {
  const TripItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.pricePerPerson,
    this.detail,
  });

  final String id;
  final TripItemKind kind;
  final String title;
  final String? detail;
  final int pricePerPerson;

  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind.name,
        'title': title,
        'detail': detail,
        'price': pricePerPerson,
      };

  static TripItem fromJson(Map<String, Object?> json) => TripItem(
        id: json['id']! as String,
        kind: TripItemKind.values.byName(json['kind']! as String),
        title: json['title']! as String,
        detail: json['detail'] as String?,
        pricePerPerson: (json['price']! as num).toInt(),
      );
}

/// A trip plan saved on this device.
///
/// This is a local plan only — it is not a booking request, nothing is sent
/// to a server, and no payment is involved.
class TripPlan {
  const TripPlan({
    required this.id,
    required this.title,
    required this.createdAt,
    this.region,
    this.image,
    this.date,
    this.people = 1,
    this.items = const [],
  });

  final String id;
  final String title;
  final String? region;
  final String? image;
  final DateTime? date;
  final int people;
  final List<TripItem> items;
  final DateTime createdAt;

  /// Total for the whole group, in JOD.
  int get total =>
      items.fold<int>(0, (sum, item) => sum + item.pricePerPerson) * people;

  TripPlan copyWith({
    String? title,
    DateTime? date,
    bool clearDate = false,
    int? people,
    List<TripItem>? items,
  }) =>
      TripPlan(
        id: id,
        title: title ?? this.title,
        region: region,
        image: image,
        date: clearDate ? null : (date ?? this.date),
        people: people ?? this.people,
        items: items ?? this.items,
        createdAt: createdAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'region': region,
        'image': image,
        'date': date?.toIso8601String(),
        'people': people,
        'items': items.map((i) => i.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  static TripPlan fromJson(Map<String, Object?> json) => TripPlan(
        id: json['id']! as String,
        title: json['title']! as String,
        region: json['region'] as String?,
        image: json['image'] as String?,
        date: json['date'] == null
            ? null
            : DateTime.parse(json['date']! as String),
        people: (json['people'] as num?)?.toInt() ?? 1,
        items: ((json['items'] as List?) ?? const [])
            .map((e) => TripItem.fromJson(Map<String, Object?>.from(e as Map)))
            .toList(),
        createdAt: DateTime.parse(json['createdAt']! as String),
      );
}
