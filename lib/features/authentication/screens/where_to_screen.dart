
import 'package:flutter/material.dart';
import 'all_set_screen.dart';

class WhereToScreen extends StatefulWidget {
  const WhereToScreen({super.key});

  @override
  State<WhereToScreen> createState() => _WhereToScreenState();
}

class _WhereToScreenState extends State<WhereToScreen> {
  static const Color background = Color(0xFFF8F5EE);
  static const Color dark = Color(0xFF292724);
  static const Color border = Color(0xFFE6DED1);
  static const Color muted = Color(0xFF8B857B);
  static const Color sand = Color(0xFFEDE3D2);

  final List<String> destinations = [
    'Petra',
    'Wadi Rum',
    'Dana',
    'Ajloun',
    'Dead Sea',
    'Mujib',
    'Jerash',
    'Aqaba',
    'Amman',
  ];

  final Set<String> selectedDestinations = {
    'Wadi Rum',
    'Dana',
    'Ajloun',
  };

  String selectedActivity = 'Moderate';

  void toggleDestination(String name) {
    setState(() {
      if (selectedDestinations.contains(name)) {
        selectedDestinations.remove(name);
      } else {
        selectedDestinations.add(name);
      }
    });
  }

  Widget destinationChip(String name) {
    final bool selected = selectedDestinations.contains(name);

    return GestureDetector(
      onTap: () => toggleDestination(name),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: selected ? dark : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: selected ? dark : border,
          ),
        ),
        child: Text(
          name,
          style: TextStyle(
            color: selected ? Colors.white : dark,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget activityCard(String title, String subtitle) {
    final bool selected = selectedActivity == title;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedActivity = title;
        });
      },
      child: Container(
        height: 76,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected ? dark : border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: const BoxDecoration(
                color: sand,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.hiking_outlined,
                color: dark,
                size: 23,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: dark,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            Container(
              width: 23,
              height: 23,
              decoration: BoxDecoration(
                color: selected ? dark : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? dark : border,
                  width: 1.5,
                ),
              ),
              child: selected
                  ? const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 15,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  // FINISH -> ALL SET
  void finish() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AllSetScreen(
          selectedDestinations: selectedDestinations.toList(),
          activityLevel: selectedActivity,
        ),
      ),
    );
  }

  Widget progressBar(Color color) {
    return Expanded(
      child: Container(
        height: 3,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 48,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Progress indicator
                    Row(
                      children: [
                        progressBar(dark),
                        const SizedBox(width: 7),
                        progressBar(dark),
                        const SizedBox(width: 7),
                        progressBar(border),
                      ],
                    ),

                    const SizedBox(height: 27),

                    const Text(
                      'Where to?',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        color: dark,
                        fontSize: 31,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Destinations
                    Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      children: destinations
                          .map(destinationChip)
                          .toList(),
                    ),

                    const SizedBox(height: 28),

                    const Text(
                      'What is your activity level?',
                      style: TextStyle(
                        color: dark,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 16),

                    activityCard(
                      'Easy',
                      'Short, flat walks',
                    ),

                    activityCard(
                      'Moderate',
                      'Half-day hikes',
                    ),

                    activityCard(
                      'Challenging',
                      'Full-day trails',
                    ),

                    const SizedBox(height: 30),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: finish,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: dark,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Finish',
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
            );
          },
        ),
      ),
    );
  }
}
