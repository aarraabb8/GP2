import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/data/backend.dart';
import '../../../core/data/live_service.dart';
import '../../planner/engine/planner_models.dart';
import '../engine/suggestion_model.dart';

/// Why a suggestion was not liked.
enum WhyNot { price, far, taste, time, been }

/// What this traveller likes, learned from the answers in the assistant. It
/// stays on the phone. Only when the traveller agrees and is signed in does an
/// answer also go to the server, where the next model is trained on it.
class TasteStore extends ChangeNotifier {
  TasteStore._();
  static final instance = TasteStore._();
  static const _key = 'jordanside_assistant_taste', _queueLimit = 100;

  Map<Interest, double> _tags = {};
  double _cheaper = 0, _nearer = 0;
  Set<String> _hidden = {};
  bool? _share;
  List<Map<String, Object?>> _waiting = [];
  Future<void>? _loading;
  bool _sending = false;

  /// Null until the traveller chose.
  bool? get share => _share;
  bool get knowsSomething => _tags.values.any((v) => v != 0) || _cheaper > 0 || _nearer > 0 || _hidden.isNotEmpty;
  bool get wantsCheaper => _cheaper > .3;
  bool get wantsNearer => _nearer > .3;

  /// Interests put first and last, strongest first.
  List<Interest> get liked => _sorted((v) => v > .15, (a, b) => b.compareTo(a));
  List<Interest> get disliked => _sorted((v) => v < -.15, (a, b) => a.compareTo(b));
  List<Interest> _sorted(bool Function(double) test, int Function(double, double) order) =>
      [for (final e in _tags.entries.where((e) => test(e.value)).toList()..sort((a, b) => order(a.value, b.value))) e.key];

  bool hides(String id) => _hidden.contains(id);

  /// Added to the score of the model.
  double bonus(SuggestionTrip t, SuggestionItem o) {
    var s = o.tags.isEmpty ? 0.0 : o.tags.fold(0.0, (s, i) => s + (_tags[i] ?? 0)) / math.sqrt(o.tags.length);
    if (o.price != null) s -= _cheaper * 2 * math.min(1, (t.budget ?? 0) > 0 ? o.price! * t.people / t.budget! * 2 : o.price! / 40);
    if (_nearer > 0) s -= _nearer * SuggestionModel.features(t, o)[t.route.isEmpty ? 22 : 24] * 3;
    return s;
  }

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final text = (await SharedPreferences.getInstance()).getString(_key);
      if (text != null) {
        final j = jsonDecode(text) as Map<String, Object?>;
        _tags = {for (final e in (j['tags']! as Map).entries) Interest.values.byName(e.key as String): (e.value as num).toDouble()};
        _cheaper = (j['cheaper']! as num).toDouble();
        _nearer = (j['nearer']! as num).toDouble();
        _hidden = {for (final h in j['hidden']! as List) h as String};
        _share = j['share'] as bool?;
        _waiting = [for (final w in j['waiting']! as List) Map<String, Object?>.from(w as Map)];
      }
    } on Object {
      // Unreadable: start again with nothing learned.
    }
    notifyListeners();
    unawaited(_send());
  }

  Future<void> _save() async {
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode({'tags': {for (final e in _tags.entries) e.key.name: e.value}, 'cheaper': _cheaper, 'nearer': _nearer, 'hidden': _hidden.toList(), 'share': _share, 'waiting': _waiting}));
  }

  void _move(Set<Interest> tags, double by) {
    for (final t in tags) {
      _tags[t] = ((_tags[t] ?? 0) + by).clamp(-1.5, 1.5);
    }
  }

  /// [shown] are the suggestions that were on screen together, [index] the one
  /// answered. [test] is true when one of them belongs to a test account.
  /// Returns the id of the answer, for [because].
  Future<String> answer(SuggestionTrip trip, List<SuggestionItem> shown, int index, {required bool liked, bool test = false}) async {
    await load();
    _move(shown[index].tags, liked ? .3 : -.2);
    final r = math.Random.secure(), hex = [for (var i = 0; i < 32; i++) r.nextInt(16).toRadixString(16)].join();
    final id = '${hex.substring(0, 8)}-${hex.substring(8, 12)}-4${hex.substring(13, 16)}-a${hex.substring(17, 20)}-${hex.substring(20)}';
    if (_share != false) {
      _waiting.add({'id': id, 'trip': trip.toJson(), 'offers': [for (final s in shown) s.toJson()], 'chosen': index, 'liked': liked, 'why': null, 'test': test});
      if (_waiting.length > _queueLimit) _waiting.removeAt(0);
    }
    await _save();
    // A "no" waits a moment for its reason; it goes with the next one otherwise.
    if (liked) unawaited(_send());
    return id;
  }

  Future<void> because(String answerId, String itemId, SuggestionItem item, WhyNot why) async {
    switch (why) {
      case WhyNot.price:
        _move(item.tags, .2); // it was not about the interests
        _cheaper = math.min(1.5, _cheaper + .5);
      case WhyNot.far:
        _move(item.tags, .2);
        _nearer = math.min(1.5, _nearer + .5);
      case WhyNot.taste:
        _move(item.tags, -.4);
      case WhyNot.time:
        _move(item.tags, .2);
      case WhyNot.been:
        _move(item.tags, .3); // chosen before: a good sign for its kind
        _hidden.add(itemId);
    }
    for (final w in _waiting) {
      if (w['id'] == answerId) w['why'] = why.name;
    }
    await _save();
    unawaited(_send());
  }

  /// Answers from before the choice are sent only after a yes.
  Future<void> setShare(bool on) async {
    await load();
    _share = on;
    if (!on) _waiting = [];
    await _save();
    unawaited(_send());
  }

  /// Clears the phone, and the server when something may be there. Throws when
  /// the server could not be reached, so nobody believes it was deleted.
  Future<void> forget() async {
    await load();
    final server = ServerCalls.source;
    if (server != null && server.signedIn) {
      try {
        await server.call('forget_suggestion_answers');
      } on BackendFailure catch (e) {
        // A server without this function holds nothing.
        if (e.issue != BackendIssue.missing) rethrow;
      }
    }
    _tags = {};
    _cheaper = _nearer = 0;
    _hidden = {};
    _waiting = [];
    await _save();
  }

  Future<void> _send() async {
    final server = ServerCalls.source;
    if (_sending || _share != true || server == null || !server.signedIn) return;
    _sending = true;
    try {
      while (_waiting.isNotEmpty && _share == true) {
        final w = _waiting.first;
        try {
          await server.call('save_suggestion_answer', {'p_answer': w});
        } on BackendFailure catch (e) {
          if (e.issue != BackendIssue.refused) rethrow; // a refused one would hold up the others
        }
        _waiting.remove(w);
        await _save();
      }
    } on Object {
      // Offline, or the server does not have this yet: they wait on the phone.
    } finally {
      _sending = false;
    }
  }

  @visibleForTesting
  int get waiting => _waiting.length;

  @visibleForTesting
  void clear() {
    _tags = {};
    _cheaper = _nearer = 0;
    _hidden = {};
    _waiting = [];
    _share = null;
    _loading = null;
  }
}
