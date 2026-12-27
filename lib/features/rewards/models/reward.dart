import 'package:flutter/material.dart';

/// Where points can be spent.
enum RewardCategory {
  restaurants('Restaurants', 'مطاعم', Icons.restaurant_outlined),
  rides('Rides and delivery', 'مشاوير وتوصيل', Icons.local_taxi_outlined),
  trips('Trips', 'رحلات', Icons.map_outlined),
  gifts('Gifts', 'هدايا', Icons.card_giftcard_outlined);

  const RewardCategory(this.nameEn, this.nameAr, this.icon);
  final String nameEn, nameAr;
  final IconData icon;
}

/// What the traveller receives.
enum RewardKind {
  voucher('Voucher', 'قسيمة'),
  code('Code', 'كود'),
  discount('Discount', 'خصم'),
  gift('Gift', 'هدية'),
  inApp('In the app', 'بالتطبيق'),
  inYourName('In your name', 'باسمك');

  const RewardKind(this.nameEn, this.nameAr);
  final String nameEn, nameAr;
}

/// Something points can be exchanged for.
///
/// [RewardCatalog] is SAMPLE CONTENT: no partner has agreed to any of these.
/// The screens say so and every code starts with "DEMO".
@immutable
class Reward {
  const Reward({
    required this.id,
    required this.category,
    required this.kind,
    required this.cost,
    required this.level,
    required this.titleEn,
    required this.titleAr,
    required this.whereEn,
    required this.whereAr,
    required this.getEn,
    required this.getAr,
    required this.useEn,
    required this.useAr,
    this.days = 30,
    this.sample = true,
  });

  /// A reward an admin added after a partner agreed.
  factory Reward.fromServer(Map<String, Object?> j) {
    final kind = RewardKind.values.byName(j['kind']! as String);
    return Reward(
      id: j['id']! as String,
      category: RewardCategory.values.byName(j['category']! as String),
      kind: kind,
      cost: (j['cost']! as num).toInt(),
      level: (j['level']! as num).toInt(),
      titleEn: j['title_en']! as String,
      titleAr: j['title_ar']! as String,
      whereEn: j['partner_en']! as String,
      whereAr: j['partner_ar']! as String,
      getEn: kind.nameEn,
      getAr: kind.nameAr,
      useEn: j['use_en']! as String,
      useAr: j['use_ar']! as String,
      days: (j['days']! as num).toInt(),
      sample: false,
    );
  }

  final String id;
  final RewardCategory category;
  final RewardKind kind;
  final int cost;

  /// Lowest level number that may take it: 1 Bronze, 2 Silver, 3 Gold.
  final int level;
  final String titleEn, titleAr, whereEn, whereAr, getEn, getAr;

  /// How to use it, one sentence.
  final String useEn, useAr;
  final int days;

  /// False when it comes from the server.
  final bool sample;
}

abstract final class RewardCatalog {
  static Reward? byId(String id) => all.where((r) => r.id == id).firstOrNull;

  static const petraCoverId = 'cover-petra';

  static const List<Reward> all = [
    Reward(
      id: 'meal-15', category: RewardCategory.restaurants, kind: RewardKind.voucher, cost: 120, level: 1,
      titleEn: '15% off at a restaurant', titleAr: 'خصم 15% بمطعم',
      whereEn: 'Sample restaurant, Amman', whereAr: 'مطعم تجريبي، عمّان',
      getEn: 'A voucher to show', getAr: 'قسيمة بتفرجيها للمطعم',
      useEn: 'The restaurant checks the code and takes 15% off the bill.', useAr: 'المطعم بتأكد من الرمز وبخصم 15% من الفاتورة.',
    ),
    Reward(
      id: 'dessert', category: RewardCategory.restaurants, kind: RewardKind.voucher, cost: 80, level: 1,
      titleEn: 'Free dessert with a meal', titleAr: 'حلو مجاني مع الوجبة',
      whereEn: 'Sample restaurant, Amman', whereAr: 'مطعم تجريبي، عمّان',
      getEn: 'A voucher to show', getAr: 'قسيمة بتفرجيها للمطعم',
      useEn: 'The restaurant checks the code and brings the dessert.', useAr: 'المطعم بتأكد من الرمز وبجيبلك الحلو.',
    ),
    Reward(
      id: 'dinner-two', category: RewardCategory.restaurants, kind: RewardKind.voucher, cost: 400, level: 2,
      titleEn: 'Dinner for two, JOD 15 off', titleAr: 'عشا لشخصين، خصم 15 د.أ',
      whereEn: 'Sample restaurant, Madaba', whereAr: 'مطعم تجريبي، مادبا',
      getEn: 'A voucher to show', getAr: 'قسيمة بتفرجيها للمطعم',
      useEn: 'The restaurant checks the code and takes JOD 15 off the bill.', useAr: 'المطعم بتأكد من الرمز وبخصم 15 د.أ من الفاتورة.',
    ),
    Reward(
      id: 'ride-2', category: RewardCategory.rides, kind: RewardKind.code, cost: 100, level: 1,
      titleEn: 'JOD 2 ride app code', titleAr: 'كود 2 د.أ لتطبيق مشاوير',
      whereEn: 'Sample ride app', whereAr: 'تطبيق مشاوير تجريبي',
      getEn: 'A code to copy', getAr: 'كود بتنسخه',
      useEn: 'Paste it before you book. One ride.', useAr: 'الصقه قبل ما تطلب. مشوار واحد.',
    ),
    Reward(
      id: 'food-2', category: RewardCategory.rides, kind: RewardKind.code, cost: 100, level: 1,
      titleEn: 'JOD 2 food delivery code', titleAr: 'كود 2 د.أ لتطبيق توصيل أكل',
      whereEn: 'Sample delivery app', whereAr: 'تطبيق توصيل تجريبي',
      getEn: 'A code to copy', getAr: 'كود بتنسخه',
      useEn: 'Paste it before you order. One order.', useAr: 'الصقه قبل ما تطلب. طلب واحد.',
    ),
    Reward(
      id: 'trip-10', category: RewardCategory.trips, kind: RewardKind.discount, cost: 250, level: 2,
      titleEn: 'JOD 10 off a group trip', titleAr: 'خصم 10 د.أ على رحلة جماعية',
      whereEn: 'Any group trip in the app', whereAr: 'أي رحلة جماعية بالتطبيق',
      getEn: 'A discount code', getAr: 'رمز خصم',
      useEn: 'Show it to your guide when you pay. The guide takes JOD 10 off.', useAr: 'فرجيه للمرشد لما تدفع. المرشد بخصم 10 د.أ.',
      days: 60,
    ),
    Reward(
      id: 'friend-half', category: RewardCategory.trips, kind: RewardKind.discount, cost: 600, level: 3,
      titleEn: 'Bring a friend at half price', titleAr: 'جيب صاحبك بنص السعر',
      whereEn: 'Any group trip in the app', whereAr: 'أي رحلة جماعية بالتطبيق',
      getEn: 'A discount code', getAr: 'رمز خصم',
      useEn: 'Show it to your guide. Your friend’s seat is half price.', useAr: 'فرجيه للمرشد. مقعد صاحبك بنص السعر.',
      days: 60,
    ),
    Reward(
      id: petraCoverId, category: RewardCategory.gifts, kind: RewardKind.inApp, cost: 150, level: 2,
      titleEn: 'Petra passport cover', titleAr: 'غلاف جواز البترا',
      whereEn: 'Your digital passport', whereAr: 'جوازك الرقمي',
      getEn: 'A new cover', getAr: 'غلاف جديد',
      useEn: 'It is on your passport now.', useAr: 'صار على جوازك.',
    ),
    Reward(
      id: 'tree', category: RewardCategory.gifts, kind: RewardKind.inYourName, cost: 150, level: 1,
      titleEn: 'Plant a tree in Ajloun', titleAr: 'ازرع شجرة بعجلون',
      whereEn: 'Ajloun, sample project', whereAr: 'عجلون، مشروع تجريبي',
      getEn: 'A tree in your name', getAr: 'شجرة باسمك',
      useEn: 'The planting team uses this code for your name.', useAr: 'فريق الزراعة بستخدم الرمز لاسمك.',
    ),
    Reward(
      id: 'print-photo', category: RewardCategory.gifts, kind: RewardKind.gift, cost: 200, level: 2,
      titleEn: 'Printed photo of your trip', titleAr: 'صورة مطبوعة من رحلتك',
      whereEn: 'Sample print shop, Amman', whereAr: 'مطبعة تجريبية، عمّان',
      getEn: 'A code for pickup', getAr: 'رمز للاستلام',
      useEn: 'Show the code and choose your photo.', useAr: 'فرجي الرمز واختار صورتك.',
    ),
    Reward(
      id: 'souvenir', category: RewardCategory.gifts, kind: RewardKind.gift, cost: 300, level: 2,
      titleEn: 'Souvenir from a local workshop', titleAr: 'تذكار من مشغل محلي',
      whereEn: 'Sample workshop, Madaba', whereAr: 'مشغل تجريبي، مادبا',
      getEn: 'A code for pickup', getAr: 'رمز للاستلام',
      useEn: 'Show the code at the workshop.', useAr: 'فرجي الرمز بالمشغل.',
    ),
    Reward(
      id: 'printed-passport', category: RewardCategory.gifts, kind: RewardKind.gift, cost: 700, level: 3,
      titleEn: 'Printed passport with your stamps', titleAr: 'جواز مطبوع بأختامك',
      whereEn: 'JordanSide, sample', whereAr: 'JordanSide، تجريبي',
      getEn: 'A code for pickup', getAr: 'رمز للاستلام',
      useEn: 'Show the code when you collect it.', useAr: 'فرجي الرمز لما تستلمه.',
    ),
  ];
}

/// A reward the traveller has taken.
@immutable
class Voucher {
  const Voucher({
    required this.id,
    required this.rewardId,
    required this.code,
    required this.cost,
    required this.takenAt,
    required this.until,
    this.usedAt,
  });

  final String id, rewardId, code;
  final int cost;
  final DateTime takenAt, until;
  final DateTime? usedAt;

  bool isReady(DateTime now) => usedAt == null && !now.isAfter(until);
  bool isEnded(DateTime now) => usedAt == null && now.isAfter(until);

  Voucher used(DateTime at) =>
      Voucher(id: id, rewardId: rewardId, code: code, cost: cost, takenAt: takenAt, until: until, usedAt: at);

  Map<String, Object?> toJson() => {
        'id': id,
        'reward': rewardId,
        'code': code,
        'cost': cost,
        'taken_at': takenAt.toUtc().toIso8601String(),
        'until': until.toUtc().toIso8601String(),
        'used_at': usedAt?.toUtc().toIso8601String(),
      };

  static Voucher fromJson(Map<String, Object?> j) => Voucher(
        id: j['id']! as String,
        rewardId: j['reward']! as String,
        code: j['code']! as String,
        cost: (j['cost']! as num).toInt(),
        takenAt: DateTime.parse(j['taken_at']! as String).toLocal(),
        until: DateTime.parse(j['until']! as String).toLocal(),
        usedAt: j['used_at'] == null ? null : DateTime.parse(j['used_at']! as String).toLocal(),
      );
}
