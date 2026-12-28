import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../planner/engine/planner_models.dart';

enum SuggestionKind { place, trip, activity, food }

/// What the model may know about the traveller. No name, text or place of stay.
@immutable
class SuggestionTrip {
  const SuggestionTrip({required this.days, this.month = 0, this.people = 2, this.kids = false, this.budget, this.interests = const {}, this.arrival = JordanTown.amman, this.route = const {}});

  /// [month] 0 is not known.
  final int days, month, people;
  final bool kids;

  /// For the whole trip and everyone, in JOD.
  final double? budget;
  final Set<Interest> interests;
  final JordanTown arrival;

  /// Towns the trip already has.
  final Set<JordanTown> route;

  Map<String, Object?> toJson() => {
        'days': days, 'month': month, 'people': people, 'kids': kids, 'budget': budget, 'arrival': arrival.name,
        'interests': [for (final i in interests) i.name], 'route': [for (final t in route) t.name], //
      };

  factory SuggestionTrip.fromJson(Map<String, Object?> j) => SuggestionTrip(
        days: (j['days']! as num).toInt(),
        month: (j['month']! as num).toInt(),
        people: (j['people']! as num).toInt(),
        kids: j['kids']! as bool,
        budget: (j['budget'] as num?)?.toDouble(),
        interests: {for (final i in j['interests']! as List) Interest.values.byName(i as String)},
        arrival: JordanTown.values.byName(j['arrival']! as String),
        route: {for (final t in j['route']! as List) JordanTown.values.byName(t as String)},
      );
}

/// One thing that can be suggested, as the model sees it.
@immutable
class SuggestionItem {
  const SuggestionItem({required this.kind, required this.town, this.tags = const {}, required this.hours, this.price, this.hard = false, this.pop = 0});
  final SuggestionKind kind;
  final JordanTown town;
  final Set<Interest> tags;
  final double hours;

  /// For each person in JOD; null when it is not known.
  final double? price;
  final bool hard;

  /// How many real trips had this place, 0 to 1. Always 0 for what can be booked.
  final double pop;

  Map<String, Object?> toJson() => {'kind': kind.name, 'town': town.name, 'tags': [for (final t in tags) t.name], 'hours': hours, 'price': price, 'hard': hard, 'pop': pop};

  factory SuggestionItem.fromJson(Map<String, Object?> j) => SuggestionItem(
        kind: SuggestionKind.values.byName(j['kind']! as String),
        town: JordanTown.values.byName(j['town']! as String),
        tags: {for (final t in j['tags']! as List) Interest.values.byName(t as String)},
        hours: (j['hours']! as num).toDouble(),
        price: (j['price'] as num?)?.toDouble(),
        hard: j['hard']! as bool,
        pop: (j['pop']! as num).toDouble(),
      );
}

/// Orders places, trips, activities and food for one traveller. Trained by
/// ai/suggestions/train.py on real trips (places) and on generated examples
/// (money, group size, children); see ai/suggestions/README.md.
class SuggestionModel {
  SuggestionModel._(this._layers, this._pop);

  factory SuggestionModel.parse(String json) {
    final j = jsonDecode(json) as Map<String, Object?>, w = j['weights']! as List;
    List<double> row(Object? r) => [for (final v in r! as List) (v as num).toDouble()];
    return SuggestionModel._([
      for (var i = 0; i < w.length; i += 2) ([for (final r in w[i] as List) row(r)], row(w[i + 1])),
    ], {for (final e in (j['pop']! as Map).entries) e.key as String: (e.value as num).toDouble()});
  }

  /// Null until [load] is done; the app then keeps its older order.
  static SuggestionModel? instance;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= rootBundle.loadString('assets/ai/suggestion_model.json').then<void>((s) => instance = SuggestionModel.parse(s)).catchError((Object _) {
        _loading = null; // The older order stays; the next screen tries again.
      });

  final List<(List<List<double>>, List<double>)> _layers;
  final Map<String, double> _pop;

  double popOf(String placeId) => _pop[placeId] ?? 0;
  bool knows(String placeId) => _pop.containsKey(placeId);

  double score(SuggestionTrip trip, SuggestionItem item) {
    var x = features(trip, item);
    for (final (i, (w, b)) in _layers.indexed) {
      x = [
        for (var r = 0; r < w.length; r++)
          () {
            var s = b[r];
            for (var c = 0; c < x.length; c++) {
              s += w[r][c] * x[c];
            }
            if (i == _layers.length - 1) return s;
            final e = math.exp(2 * s.clamp(-20.0, 20.0));
            return (e - 1) / (e + 1);
          }(),
      ];
    }
    return x.single;
  }

  static double _km(JordanTown a, JordanTown b) {
    const rad = math.pi / 180;
    final x = (b.lng - a.lng) * rad * math.cos((a.lat + b.lat) / 2 * rad), y = (b.lat - a.lat) * rad;
    return 6371 * math.sqrt(x * x + y * y);
  }

  /// The same numbers, in the same order, as ai/suggestions/features.py.
  static List<double> features(SuggestionTrip t, SuggestionItem o) {
    double on(bool b) => b ? 1 : 0;
    final days = math.max(1, t.days), far = _km(t.arrival, o.town) / 300;
    final near = t.route.isEmpty ? 0.0 : t.route.map((r) => _km(r, o.town)).reduce(math.min) / 300;
    final out = o.tags.any(const {Interest.nature, Interest.hiking, Interest.desert}.contains);
    final warm = const {JordanTown.aqaba, JordanTown.deadSea, JordanTown.wadiRum}.contains(o.town);
    final winter = const {12, 1, 2}.contains(t.month), summer = const {6, 7, 8}.contains(t.month);
    final hasBudget = (t.budget ?? 0) > 0, share = o.price != null && hasBudget ? o.price! * t.people / t.budget! : 0.0;
    return [
      t.interests.isEmpty ? 0 : t.interests.intersection(o.tags).length / t.interests.length,
      on(t.interests.isEmpty),
      for (final i in Interest.values) on(t.interests.contains(i) && o.tags.contains(i)),
      for (final i in Interest.values) on(o.tags.contains(i)),
      far, far / days, near, on(t.route.isNotEmpty), math.min(days, 14) / 14, o.pop, o.pop / days, math.min(o.hours / (8 * days), 2),
      on(winter && out), on(winter && warm), on(summer && out), on(summer && o.town == JordanTown.aqaba),
      on(t.kids && o.hard), on(t.kids), math.min(t.people, 12) / 12, math.min(share, 2), on(share > 1), on(o.price != null), on(hasBudget),
      for (final k in SuggestionKind.values) on(o.kind == k),
    ];
  }
}
