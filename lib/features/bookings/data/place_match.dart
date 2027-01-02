import '../../discover/models/discover_item.dart';
import '../../discover/models/live_destination.dart';
import '../../discover/models/place_data.dart';
import '../../planner/engine/planner_catalog.dart';
import '../../planner/engine/planner_models.dart';
import '../models/group_trip.dart';

// The server stores where a trip goes as text, not as a link to a place, so
// a trip is matched to a place by name. English only: every trip has it.

/// Names that mean the same place for a visitor.
const _sameAs = {
  'little petra': 'littlepetra',
  'siq al barid': 'littlepetra',
  'beidha': 'littlepetra',
  'wadi musa': 'petra',
  'rum village': 'wadi rum',
  'sweimeh': 'dead sea',
  'as salt': 'salt',
  'jabal al qal a': 'amman',
  'jabal al weibdeh': 'amman',
  'ras al ain': 'amman',
};

/// "North of Karak" is not Karak.
final _nearby = RegExp(r'^(north|south|east|west|near|between)\b', caseSensitive: false);

String _plain(String s) {
  var t = s.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();
  _sameAs.forEach((from, to) => t = ' $t '.replaceAll(' $from ', ' $to ').trim());
  return t;
}

bool _has(String text, String name) => ' $text '.contains(' $name ');

/// The names [place] is known by: its own name and its town.
Set<String> _namesOf(PlaceData place) {
  final names = {_plain(place.name.split(RegExp('[(:&]')).first)};
  if (place is DiscoverItem) {
    // A server place without a town of its own only knows its governorate,
    // which is far too wide: Wadi Rum is in Aqaba.
    final onlyGovernorate = place is LiveDestination && place.areaEn == place.governorate.nameEn;
    if (!onlyGovernorate && !_nearby.hasMatch(place.areaEn)) names.add(_plain(place.areaEn.split(',').first));
  } else {
    names.add(_plain(place.region.split(',').first));
  }
  return names..removeWhere((n) => n.length < 4);
}

/// Whether [text] ("Petra", "Jerash & Ajloun") names [place] or its town.
bool namesPlace(String text, PlaceData place) {
  final t = _plain(text);
  return t.length >= 4 && _namesOf(place).any((n) => _has(t, n) || _has(n, t));
}

/// The youngest age that suits the places named in [texts] (what a guide typed
/// as title and destination, in English or Arabic), and the place behind it.
/// 0 when our list of places knows no limit.
(int, PlannerPlace?) placeAge(Iterable<String> texts) {
  (int, PlannerPlace?) best = (0, null);
  for (final p in PlannerCatalog.places) {
    final age = p.minAge > 0 ? p.minAge : (p.walk == Walk.hard ? PlannerPlace.hardWalkAge : 0);
    if (age <= best.$1) continue;
    final en = _plain(p.nameEn);
    final named = texts.any((text) {
      final t = _plain(text), raw = text.trim();
      // Part of the name is enough only for a place with a real age limit:
      // "Petra" alone does not mean the climb to the High Place.
      return (en.isNotEmpty && _has(t, en)) ||
          raw.contains(p.nameAr) ||
          (p.minAge > 0 && (t.length >= 8 && _has(en, t) || raw.length >= 8 && p.nameAr.contains(raw)));
    });
    if (named) best = (age, p);
  }
  return best;
}

/// Whether [trip] goes to [place].
bool tripVisits(GroupTrip trip, PlaceData place) {
  if (namesPlace(trip.destinationEn, place)) return true;
  final title = _plain(trip.titleEn);
  return _has(title, _plain(place.name.split(RegExp('[(:&]')).first));
}
