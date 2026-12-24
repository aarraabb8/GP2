import '../../discover/models/discover_item.dart';
import '../../discover/models/live_destination.dart';
import '../../discover/models/place_data.dart';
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

/// Whether [trip] goes to [place].
bool tripVisits(GroupTrip trip, PlaceData place) {
  if (namesPlace(trip.destinationEn, place)) return true;
  final title = _plain(trip.titleEn);
  return _has(title, _plain(place.name.split(RegExp('[(:&]')).first));
}
