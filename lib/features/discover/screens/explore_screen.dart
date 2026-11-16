import 'package:flutter/material.dart';
import '../widgets/discover_widgets.dart';
import 'results_screen.dart';
import 'home_screen.dart';
import 'saved_screen.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cards = <(String, String, String)>[
      ('Hiking', 'assets/images/discover/dana_village.png', 'Hiking'),
      ('Camping', 'assets/images/discover/wadi_rum_camp.png', 'Camping'),
      ('Culture & heritage', 'assets/images/discover/petra_siq.png', 'Culture'),
      ('Desert safari', 'assets/images/discover/desert_safari.png', 'Safari'),
      ('Local food', 'assets/images/discover/jordan_food.png', 'Food'),
      ('Dead Sea', 'assets/images/discover/dead_sea.png', 'Nature'),
    ];

    void open(String term) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ResultsScreen(query: term)),
      );
    }

    return Scaffold(
      backgroundColor: cream,
      bottomNavigationBar: DiscoverNav(
        selected: 1,
        onTap: (i) {
          if (i == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
            );
          } else if (i == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SavedScreen()),
            );
          } else if (i != 1) {
            showDiscoverPending(context, i == 2 ? 'Trips' : 'Profile');
          }
        },
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            const Text(
              'Explore',
              style: TextStyle(
                fontFamily: 'Georgia',
                color: ink,
                fontSize: 31,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),

            InkWell(
              onTap: () => open(''),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search, size: 18, color: soft),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Where to next?',
                        style: TextStyle(fontSize: 12, color: soft),
                      ),
                    ),
                    Icon(Icons.tune, size: 17, color: soft),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 17),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 9,
                mainAxisSpacing: 9,
                childAspectRatio: 1.12,
              ),
              itemCount: cards.length,
              itemBuilder: (context, i) {
                final c = cards[i];

                return InkWell(
                  onTap: () => open(c.$3),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        placePhoto(c.$2),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Color(0xA8000000)],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 9,
                          bottom: 10,
                          child: Text(
                            c.$1,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
