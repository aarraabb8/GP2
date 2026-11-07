
import 'package:flutter/material.dart';

class AllSetScreen extends StatefulWidget {
  final List<String> selectedDestinations;
  final String activityLevel;

  const AllSetScreen({
    super.key,
    this.selectedDestinations = const [],
    this.activityLevel = 'Moderate',
  });

  @override
  State<AllSetScreen> createState() => _AllSetScreenState();
}

class _AllSetScreenState extends State<AllSetScreen> {
  static const Color background = Color(0xFFF8F5EE);
  static const Color dark = Color(0xFF292724);
  static const Color accent = Color(0xFFB75A3C);
  static const Color muted = Color(0xFF8B857B);

  final Set<String> favorites = {};

  final List<Map<String, String>> recommendations = [
    {
      'name': 'Dana Village Trail',
      'location': 'Tafilah',
      'rating': '4.8',
      'price': '30',
      'image': 'assets/images/dana.png',
    },
    {
      'name': 'Ajloun Forest Walk',
      'location': 'Ajloun',
      'rating': '4.7',
      'price': '22',
      'image': 'assets/images/ajloun.png',
    },
    {
      'name': 'Wadi Rum Sunset',
      'location': 'Aqaba',
      'rating': '4.9',
      'price': '38',
      'image': 'assets/images/wadi_rum.png',
    },
  ];

  Widget buildRecommendationCard(Map<String, String> item) {
    final String name = item['name']!;
    final bool isFavorite = favorites.contains(name);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Image.asset(
              item['image']!,
              width: 90,
              height: 90,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 90,
                  height: 90,
                  color: const Color(0xFFEDE3D2),
                  child: const Icon(
                    Icons.landscape_outlined,
                    color: accent,
                  ),
                );
              },
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 7),

                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: muted,
                      size: 14,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      item['location']!,
                      style: const TextStyle(
                        color: muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Row(
                  children: [
                    const Icon(
                      Icons.star,
                      color: Color(0xFFC7A264),
                      size: 15,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item['rating']!,
                      style: const TextStyle(
                        color: dark,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'JOD ${item['price']}',
                      style: const TextStyle(
                        color: dark,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          IconButton(
            onPressed: () {
              setState(() {
                if (isFavorite) {
                  favorites.remove(name);
                } else {
                  favorites.add(name);
                }
              });
            },
            icon: Icon(
              isFavorite
                  ? Icons.favorite
                  : Icons.favorite_border,
              color: isFavorite ? accent : muted,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }

  void startExploring() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Home screen will be connected next!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 38,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Color(0xFFEDE3D2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome_outlined,
                  color: accent,
                  size: 29,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Picked for you',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  color: dark,
                  fontSize: 31,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 23),

              ...recommendations.map(buildRecommendationCard),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: startExploring,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: dark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Start exploring',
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
