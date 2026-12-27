import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/demo/demo_mode.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import 'where_to_screen.dart';

import 'auth_gate.dart';
import 'onboarding_storage.dart';
import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/js_palette.dart';

class AllSetScreen extends StatefulWidget {
  final List<String> selectedDestinations;
  final List<String> selectedInterests;
  final String activityLevel;

  const AllSetScreen({
    super.key,
    this.selectedDestinations = const [],
    this.selectedInterests = const [],
    this.activityLevel = 'Moderate',
  });

  @override
  State<AllSetScreen> createState() => _AllSetScreenState();
}

class _AllSetScreenState extends State<AllSetScreen> {
  static Color get background => JsPalette.canvas;
  static Color get dark => JsPalette.text;
  static Color get accent => JsPalette.primary;
  static Color get muted => JsPalette.muted;

  final Set<String> favorites = {};
  bool isSavingOnboarding = false;

  // Temporary frontend recommendations.
  static const List<Map<String, dynamic>> places = [
    {
      'id': 'amman_downtown',
      'name': 'Downtown Heritage Walk',
      'nameAr': 'جولة تراثية في وسط البلد',
      'governorate': 'Amman',
      'areas': ['Downtown Amman', 'Jabal Amman', 'Rainbow Street'],
      'interests': ['Culture & Traditions', 'Local Food'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'amman_iraq',
      'name': 'Iraq Al Amir Exploration',
      'nameAr': 'استكشاف عراق الأمير',
      'governorate': 'Amman',
      'areas': ['Iraq Al Amir', 'Naour'],
      'interests': ['Hidden Gems', 'History & Heritage', 'Hiking & Nature'],
      'level': 'Moderate',
      'image': '',
    },
    {
      'id': 'amman_weibdeh',
      'name': 'Jabal Al Weibdeh Art Walk',
      'nameAr': 'جولة فنية في جبل اللويبدة',
      'governorate': 'Amman',
      'areas': ['Jabal Al Weibdeh'],
      'interests': ['Culture & Traditions', 'Local Food'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'irbid_ummqais',
      'name': 'Umm Qais Heritage Walk',
      'nameAr': 'جولة تراثية في أم قيس',
      'governorate': 'Irbid',
      'areas': ['Umm Qais', 'Bani Kinana'],
      'interests': ['History & Heritage', 'Hiking & Nature'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'irbid_pella',
      'name': 'Pella Archaeological Visit',
      'nameAr': 'زيارة آثار طبقة فحل',
      'governorate': 'Irbid',
      'areas': ['Pella', 'Al Aghwar Al Shamaliyah'],
      'interests': ['History & Heritage', 'Hidden Gems'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'zarqa_azraq',
      'name': 'Azraq Wetland Visit',
      'nameAr': 'زيارة محمية الأزرق المائية',
      'governorate': 'Zarqa',
      'areas': ['Azraq'],
      'interests': ['Hiking & Nature', 'Hidden Gems'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'zarqa_castles',
      'name': 'Desert Castles Discovery',
      'nameAr': 'اكتشاف قصور الصحراء',
      'governorate': 'Zarqa',
      'areas': ['Qasr Amra', 'Qasr Al Hallabat'],
      'interests': ['History & Heritage', 'Desert Experiences'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'balqa_salt',
      'name': 'As Salt Heritage Walk',
      'nameAr': 'جولة تراثية في السلط',
      'governorate': 'Balqa',
      'areas': ['As Salt'],
      'interests': ['Culture & Traditions', 'Local Food'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'balqa_zai',
      'name': 'Zai Countryside Walk',
      'nameAr': 'جولة في ريف زي',
      'governorate': 'Balqa',
      'areas': ['Zai', 'Allan'],
      'interests': ['Hiking & Nature', 'Camping & Stargazing'],
      'level': 'Moderate',
      'image': '',
    },
    {
      'id': 'madaba_nebo',
      'name': 'Mount Nebo Visit',
      'nameAr': 'زيارة جبل نيبو',
      'governorate': 'Madaba',
      'areas': ['Mount Nebo', 'Faisaliyah'],
      'interests': ['History & Heritage'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'madaba_mukawir',
      'name': 'Mukawir Hill Exploration',
      'nameAr': 'استكشاف تلة مكاور',
      'governorate': 'Madaba',
      'areas': ['Mukawir', 'Dhiban'],
      'interests': ['Hiking & Nature', 'History & Heritage'],
      'level': 'Moderate',
      'image': '',
    },
    {
      'id': 'karak_castle',
      'name': 'Karak Castle Discovery',
      'nameAr': 'اكتشاف قلعة الكرك',
      'governorate': 'Karak',
      'areas': ['Karak City', 'Karak Castle'],
      'interests': ['History & Heritage'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'karak_mujib',
      'name': 'Wadi Mujib Adventure',
      'nameAr': 'مغامرة وادي الموجب',
      'governorate': 'Karak',
      'areas': ['Wadi Mujib'],
      'interests': ['Adventure', 'Hiking & Nature'],
      'level': 'Challenging',
      'image': '',
    },
    {
      'id': 'tafilah_dana',
      'name': 'Dana Village Trail',
      'nameAr': 'مسار قرية ضانا',
      'governorate': 'Tafilah',
      'areas': ['Dana', 'Dana Village', 'Qadisiyah'],
      'interests': ['Hiking & Nature', 'Hidden Gems', 'Culture & Traditions'],
      'level': 'Moderate',
      'image': 'assets/images/discover/dana_village.png',
    },
    {
      'id': 'tafilah_afra',
      'name': 'Afra Springs Visit',
      'nameAr': 'زيارة ينابيع عفرا',
      'governorate': 'Tafilah',
      'areas': ['Afra'],
      'interests': ['Hidden Gems', 'Hiking & Nature'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'maan_petra',
      'name': 'Petra Heritage Exploration',
      'nameAr': 'استكشاف تراث البترا',
      'governorate': 'Ma\'an',
      'areas': ['Petra', 'Wadi Musa', 'Little Petra'],
      'interests': ['History & Heritage', 'Hiking & Nature'],
      'level': 'Moderate',
      'image': '',
    },
    {
      'id': 'maan_shobak',
      'name': 'Shobak Castle Visit',
      'nameAr': 'زيارة قلعة الشوبك',
      'governorate': 'Ma\'an',
      'areas': ['Shobak', 'Shobak Castle'],
      'interests': ['History & Heritage', 'Hidden Gems'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'aqaba_rum',
      'name': 'Wadi Rum Sunset',
      'nameAr': 'غروب وادي رم',
      'governorate': 'Aqaba',
      'areas': ['Wadi Rum', 'Rum Village', 'Disi'],
      'interests': ['Desert Experiences', 'Camping & Stargazing', 'Adventure'],
      'level': 'Easy',
      'image': 'assets/images/discover/wadi_rum_dunes.png',
    },
    {
      'id': 'aqaba_beach',
      'name': 'Aqaba Coastal Escape',
      'nameAr': 'رحلة ساحلية في العقبة',
      'governorate': 'Aqaba',
      'areas': ['Aqaba City', 'South Beach', 'Tala Bay', 'Ayla'],
      'interests': ['Adventure', 'Local Food'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'mafraq_ummjimal',
      'name': 'Umm Al Jimal Heritage Visit',
      'nameAr': 'زيارة تراث أم الجمال',
      'governorate': 'Mafraq',
      'areas': ['Umm Al Jimal'],
      'interests': ['History & Heritage', 'Hidden Gems'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'mafraq_safawi',
      'name': 'Eastern Desert Exploration',
      'nameAr': 'استكشاف البادية الشرقية',
      'governorate': 'Mafraq',
      'areas': ['Al Safawi', 'Al Ruwaished'],
      'interests': ['Desert Experiences', 'Adventure'],
      'level': 'Moderate',
      'image': '',
    },
    {
      'id': 'jerash_ruins',
      'name': 'Jerash Ancient City Walk',
      'nameAr': 'جولة في مدينة جرش الأثرية',
      'governorate': 'Jerash',
      'areas': ['Jerash City', 'Jerash Archaeological Site'],
      'interests': ['History & Heritage'],
      'level': 'Easy',
      'image': '',
    },
    {
      'id': 'jerash_dibbeen',
      'name': 'Dibbeen Forest Walk',
      'nameAr': 'جولة في غابات دبين',
      'governorate': 'Jerash',
      'areas': ['Dibbeen', 'Burma'],
      'interests': ['Hiking & Nature', 'Camping & Stargazing'],
      'level': 'Moderate',
      'image': '',
    },
    {
      'id': 'ajloun_forest',
      'name': 'Ajloun Forest Walk',
      'nameAr': 'جولة في غابات عجلون',
      'governorate': 'Ajloun',
      'areas': ['Ajloun Forest', 'Rasoun', 'Orjan'],
      'interests': ['Hiking & Nature', 'Camping & Stargazing'],
      'level': 'Easy',
      'image': 'assets/images/discover/ajloun_forest.png',
    },
    {
      'id': 'ajloun_castle',
      'name': 'Ajloun Castle Heritage Visit',
      'nameAr': 'زيارة قلعة عجلون التراثية',
      'governorate': 'Ajloun',
      'areas': ['Ajloun City', 'Ajloun Castle', 'Anjara'],
      'interests': ['History & Heritage'],
      'level': 'Easy',
      'image': 'assets/images/discover/ajloun_forest.png',
    },
  ];

  String normalize(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  int levelRank(String level) {
    switch (normalize(level)) {
      case 'easy':
        return 1;
      case 'moderate':
        return 2;
      case 'challenging':
        return 3;
      default:
        return 2;
    }
  }

  List<Map<String, dynamic>> get recommendations {
    final destinations = widget.selectedDestinations.map(normalize).toSet();

    final interests = widget.selectedInterests.map(normalize).toSet();

    final maximumLevel = levelRank(widget.activityLevel);

    final matching = places.where((place) {
      final governorate = normalize(place['governorate'] as String);

      final areas = (place['areas'] as List<String>).map(normalize).toSet();

      final matchesDestination =
          destinations.isEmpty ||
          destinations.contains(governorate) ||
          areas.intersection(destinations).isNotEmpty;

      final matchesLevel = levelRank(place['level'] as String) <= maximumLevel;

      return matchesDestination && matchesLevel;
    }).toList();

    int score(Map<String, dynamic> place) {
      final categories = (place['interests'] as List<String>)
          .map(normalize)
          .toSet();

      final areas = (place['areas'] as List<String>).map(normalize).toSet();

      final matchingInterests = categories.intersection(interests).length;

      final matchingAreas = areas.intersection(destinations).length;

      final exactLevel =
          normalize(place['level'] as String) == normalize(widget.activityLevel)
          ? 1
          : 0;

      return matchingAreas * 5 + matchingInterests * 10 + exactLevel;
    }

    matching.sort((a, b) {
      final comparison = score(b).compareTo(score(a));

      if (comparison != 0) {
        return comparison;
      }

      return (a['name'] as String).compareTo(b['name'] as String);
    });

    return matching.take(3).toList();
  }

  Widget imagePlaceholder() {
    return Container(
      width: 90,
      height: 90,
      color: JsPalette.surfaceAlt,
      child: Icon(Icons.landscape_outlined, color: accent),
    );
  }

  Widget buildRecommendationCard(Map<String, dynamic> item) {
    final id = item['id'] as String;
    final name = item['name'] as String;
    final imagePath = item['image'] as String;
    final isFavorite = favorites.contains(id);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: JsPalette.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: imagePath.isEmpty
                ? imagePlaceholder()
                : Image.asset(
                    imagePath,
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return imagePlaceholder();
                    },
                  ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(name, item['nameAr'] as String?),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 7),

                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      color: muted,
                      size: 14,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        context.tr(item['governorate'] as String, placeNameAr[item['governorate']]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted, fontSize: 11),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Text(
                  context.tr('Suggested for you', 'مقترح لك'),
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            onPressed: () {
              setState(() {
                if (isFavorite) {
                  favorites.remove(id);
                } else {
                  favorites.add(id);
                }
              });
            },
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? accent : muted,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> startExploring() async {
    if (isSavingOnboarding) return;

    // Real Supabase user, or the local demo id while demo mode is active.
    final userId = DemoMode.onboardingUserId();

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Please log in to continue.', 'يُرجى تسجيل الدخول للمتابعة.'))),
      );
      return;
    }

    setState(() => isSavingOnboarding = true);

    try {
      await OnboardingStorage.saveInterests(userId, widget.selectedInterests);

      await OnboardingStorage.markCompleted(userId);

      final realUser = DemoMode.hasRealUser;
      if (realUser) unawaited(OnboardingStorage.markAccountCompleted());

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => realUser ? const AuthGate() : const RootShell(),
        ),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('Could not save your preferences. Try again.', 'تعذّر حفظ تفضيلاتك. حاول مرة أخرى.')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSavingOnboarding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final suggestedPlaces = recommendations;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const JsBackButton(),
              const SizedBox(height: 14),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: JsPalette.surfaceAlt,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_awesome_outlined,
                  color: accent,
                  size: 29,
                ),
              ),

              const SizedBox(height: 20),

              Text(
                context.tr('Picked for you', 'اخترناها لك'),
                style: TextStyle(
                  fontFamily: 'CormorantGaramond',
                  color: dark,
                  fontSize: 31,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                context.tr('Based on your destinations and interests', 'بناءً على وجهاتك واهتماماتك'),
                style: TextStyle(color: muted, fontSize: 12),
              ),

              const SizedBox(height: 23),

              if (suggestedPlaces.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: JsPalette.surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.travel_explore, size: 36, color: accent),
                      SizedBox(height: 12),
                      Text(
                        context.tr('No matching places yet', 'لا توجد أماكن مطابقة بعد'),
                        style: TextStyle(
                          color: dark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        context.tr('Try other areas or a different activity level.', 'جرّب مناطق أخرى أو مستوى نشاط مختلفًا.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                )
              else
                ...suggestedPlaces.map(buildRecommendationCard),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isSavingOnboarding ? null : startExploring,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: dark,
                    foregroundColor: JsPalette.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: isSavingOnboarding
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: JsPalette.surface,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          context.tr('Start exploring', 'ابدأ الاستكشاف'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
