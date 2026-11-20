class PlaceData {
  final String id;
  final String name;
  final String region;
  final String category;
  final String image;
  final String price;
  final String rating;
  final String description;

  const PlaceData(
    this.id,
    this.name,
    this.region,
    this.category,
    this.image,
    this.price,
    this.rating,
    this.description,
  );
}

// Demo content to reproduce the Figma layout.
// Prices and ratings are placeholders.
const demoPlaces = <PlaceData>[
  PlaceData(
    'rum',
    'Wadi Rum Sunset',
    'Wadi Rum, Aqaba',
    'Camping',
    'assets/images/discover/wadi_rum_dunes.png',
    '38',
    '4.9',
    'Golden dunes and dramatic desert landscapes at sunset.',
  ),
  PlaceData(
    'dana',
    'Dana Village Trail',
    'Tafilah',
    'Hiking',
    'assets/images/discover/dana_village.png',
    '30',
    '4.8',
    'Explore traditional stone villages and mountain scenery.',
  ),
  PlaceData(
    'ajloun',
    'Ajloun Forest Walk',
    'Ajloun',
    'Hiking',
    'assets/images/discover/ajloun_forest.png',
    '22',
    '4.7',
    'Wander through the peaceful green forests of Ajloun.',
  ),
  PlaceData(
    'mujib',
    'Mujib Siq Trail',
    'Madaba',
    'Hiking',
    'assets/images/discover/mujib_siq.png',
    '35',
    '4.8',
    'A striking canyon route with flowing turquoise water.',
  ),
  PlaceData(
    'petra',
    'Petra Hidden Siq',
    'Wadi Musa',
    'Culture',
    'assets/images/discover/petra_siq.png',
    '25',
    '4.9',
    'A quiet side canyon, walked at sunrise with a local guide.',
  ),
  PlaceData(
    'deadsea',
    'Dead Sea Sunrise',
    'Dead Sea',
    'Nature',
    'assets/images/discover/dead_sea.png',
    '28',
    '4.6',
    'Soft sunrise light across the Dead Sea shore.',
  ),
  // Redesign V1 — places from the Figma Home, Hidden gems and AI plan.
  PlaceData(
    'amra',
    'Qusayr Amra',
    'Azraq',
    'Culture',
    'assets/images/redesign/qusayr_amra.jpg',
    '3',
    '4.8',
    'Umayyad frescoes of hunters, musicians and the zodiac sky — an '
        '8th-century desert bathhouse and UNESCO site.',
  ),
  PlaceData(
    'touqan',
    'Beit Touqan courtyard',
    'As-Salt',
    'Culture',
    'assets/images/redesign/salt_courtyard.jpg',
    '5',
    '4.7',
    'Ottoman-era yellow-stone house; mashrabiya light falls across the '
        'courtyard at 4 pm.',
  ),
  PlaceData(
    'rainbow',
    'Rainbow Street steps',
    'Jabal Amman',
    'Culture',
    'assets/images/redesign/amman_limestone.jpg',
    '0',
    '4.6',
    'Before the cafés open — the city in pure limestone.',
  ),
];

/// Places curated as "Hidden gems" (Figma K3), in display order.
const hiddenGemIds = ['amra', 'touqan', 'rainbow'];

/// Finds a demo place by id.
PlaceData? placeById(String id) {
  for (final p in demoPlaces) {
    if (p.id == id) return p;
  }
  return null;
}

// Maps onboarding interests to existing demo places.
const Map<String, List<String>> interestPlaceIds = {
  'Hidden Gems': ['amra', 'touqan', 'petra', 'dana', 'mujib'],
  'Hiking & Nature': ['dana', 'ajloun', 'mujib', 'deadsea'],
  'Camping & Stargazing': ['rum', 'dana'],
  'History & Heritage': ['amra', 'touqan', 'petra', 'dana'],
  'Local Food': [],
  'Adventure': ['mujib', 'rum', 'dana'],
  'Culture & Traditions': ['petra', 'dana'],
  'Desert Experiences': ['rum'],
};

// Rank demo places by selected interests.
// If no preferences exist, show the original demo list.
List<PlaceData> recommendedPlaces(List<String> interests) {
  if (interests.isEmpty) {
    return List<PlaceData>.from(demoPlaces);
  }

  final scores = <String, int>{};

  for (final interest in interests) {
    final matchingIds = interestPlaceIds[interest] ?? [];

    for (final id in matchingIds) {
      scores[id] = (scores[id] ?? 0) + 1;
    }
  }

  if (scores.isEmpty) {
    return List<PlaceData>.from(demoPlaces);
  }

  final matches = demoPlaces
      .where((place) => scores.containsKey(place.id))
      .toList();

  matches.sort((a, b) {
    final scoreComparison = (scores[b.id] ?? 0).compareTo(scores[a.id] ?? 0);

    if (scoreComparison != 0) {
      return scoreComparison;
    }

    return a.name.compareTo(b.name);
  });

  return matches;
}
