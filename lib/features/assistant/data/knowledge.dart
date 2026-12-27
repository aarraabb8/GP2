import 'dart:convert';

import 'package:flutter/services.dart';

import '../../food/data/restaurant_catalog.dart' show JordanTown;
import 'search_model.dart';

/// One checked record of assets/ai/knowledge.json: a place, a restaurant, an
/// experience, a way to travel or a practical topic. Made by
/// `ai/scripts/build_dataset.mjs`; a missing field means "not verified".
class Knowledge {
  Knowledge(this._r);
  final Map<String, dynamic> _r;

  String get id => _r['id'] as String;
  String get kind => _r['k'] as String;
  String name(bool ar) => _r[ar ? 'ar' : 'en'] as String;
  String about(bool ar) => _r[ar ? 'da' : 'de'] as String;
  String? governorate(bool ar) => _r[ar ? 'ga' : 'g'] as String?;
  late final JordanTown? town = JordanTown.values.where((t) => t.name == _r['t']).firstOrNull;
  late final Set<String> tags = {...(_r['tags'] as List).cast<String>()};
  late final Set<String> suits = {...(_r['f'] as List).cast<String>()};
  int? get minutes => _r['m'] as int?;

  /// Facts in both languages; null means "not verified".
  String? _said(String key, bool ar) {
    final arabic = _r['A'] as Map<String, dynamic>?;
    if (ar && arabic != null && arabic[key] != null) return arabic[key] as String;
    return _r[key] as String?;
  }

  String? fee(bool ar) => _said('fee', ar);
  String? hours(bool ar) => _said('h', ar);
  String? season(bool ar) => _said('s', ar);
  String? bestTime(bool ar) => _said('tm', ar);
  String? budget(bool ar) => _said('b', ar);
  String? access(bool ar) => _said('x', ar);
  String? transport(bool ar) => _said('tr', ar);
  String? safety(bool ar) => _said('z', ar);

  /// What travellers say. An opinion, always shown as one.
  String? opinion(bool ar) => _said('op', ar);
  String? complaint(bool ar) => _said('no', ar);
  bool get guideNeeded => _r['gd'] == true;
  late final Set<int> closedMonths = {...((_r['cm'] as List?) ?? const []).cast<int>()};
  int get minAge => _r['age'] as int? ?? 0;

  /// In the planner's own place list.
  bool get plannable => _r['pl'] == true;

  /// Id in the app's restaurant list.
  String? get restaurantId => _r['r'] as String?;
  String get confidence => _r['c'] as String;
  String get checkedOn => _r['v'] as String;
  late final List<(String, String)> sources = [for (final s in _r['src'] as List) ((s as List)[0] as String, s[1] as String)];
  List<String>? get photo => (_r['ph'] as List?)?.cast<String>();
  double? get latitude => (_r['la'] as num?)?.toDouble();
  double? get longitude => (_r['lo'] as num?)?.toDouble();

  bool get isTopic => kind == 'transport' || kind == 'practical';
  bool get isFood => kind == 'food';
}

/// The records and their search, read once from the app's files.
class KnowledgeBase {
  KnowledgeBase(List<Knowledge> all, this.search) : records = {for (final k in all) k.id: k};
  final Map<String, Knowledge> records;
  final SearchModel search;

  static KnowledgeBase parse(String json, ByteData model) =>
      KnowledgeBase([for (final r in jsonDecode(json) as List) Knowledge(r as Map<String, dynamic>)], SearchModel.read(model));

  static Future<KnowledgeBase>? _loading;
  static Future<KnowledgeBase> load() => _loading ??= () async {
        try {
          return parse(await rootBundle.loadString('assets/ai/knowledge.json'), await rootBundle.load('assets/ai/search_model.bin'));
        } on Object {
          _loading = null; // so the next open can try again
          rethrow;
        }
      }();
}
