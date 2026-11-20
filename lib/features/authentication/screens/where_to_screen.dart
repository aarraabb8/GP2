import 'package:flutter/material.dart';
import '../../../core/widgets/js_back_button.dart';
import 'all_set_screen.dart';

class WhereToScreen extends StatefulWidget {
  final List<String> selectedInterests;

  const WhereToScreen({super.key, this.selectedInterests = const []});

  @override
  State<WhereToScreen> createState() => _WhereToScreenState();
}

class _WhereToScreenState extends State<WhereToScreen> {
  static const Color background = Color(0xFFF6F4EF);
  static const Color dark = Color(0xFF141615);
  static const Color accent = Color(0xFF2E473B);
  static const Color border = Color(0xFFE2DDD2);
  static const Color muted = Color(0xFF686C67);
  static const Color sand = Color(0xFFECE8DF);

  // Governorates and suggested areas.
  // This is frontend demo data, not an official
  // exhaustive administrative database.
  final Map<String, List<String>> governorates = {
    'Amman': [
      'Downtown Amman',
      'Jabal Amman',
      'Jabal Al Weibdeh',
      'Rainbow Street',
      'Abdoun',
      'Sweifieh',
      'Dabouq',
      'Khalda',
      'Tla Al Ali',
      'Shmeisani',
      'Marj Al Hamam',
      'Naour',
      'Iraq Al Amir',
      'Sahab',
      'Al Jizah',
      'Al Qastal',
    ],
    'Irbid': [
      'Irbid City',
      'Umm Qais',
      'Pella',
      'Al Ramtha',
      'Al Husn',
      'Bani Kinana',
      'Kufr Asad',
      'Al Mazar Al Shamali',
      'Al Koura',
      'Al Aghwar Al Shamaliyah',
    ],
    'Zarqa': [
      'Zarqa City',
      'Russeifa',
      'Hashemiyah',
      'Azraq',
      'Qasr Amra',
      'Qasr Al Hallabat',
      'Dhuleil',
      'Birayn',
    ],
    'Balqa': [
      'As Salt',
      'Fuheis',
      'Mahis',
      'Ain Al Basha',
      'Al Arda',
      'Deir Alla',
      'South Shuna',
      'Zai',
      'Allan',
    ],
    'Madaba': [
      'Madaba City',
      'Mount Nebo',
      'Ma in',
      'Ma in Hot Springs',
      'Mukawir',
      'Dhiban',
      'Libb',
      'Faisaliyah',
    ],
    'Karak': [
      'Karak City',
      'Karak Castle',
      'Al Qasr',
      'Al Mazar Al Janoubi',
      'Mutah',
      'Ghor Al Safi',
      'Wadi Mujib',
      'Qatraneh',
      'Rabba',
    ],
    'Tafilah': [
      'Tafilah City',
      'Dana',
      'Dana Village',
      'Busaira',
      'Afra',
      'Al Hasa',
      'Rashadiyah',
      'Qadisiyah',
    ],
    'Ma an': [
      'Ma an City',
      'Petra',
      'Wadi Musa',
      'Little Petra',
      'Shobak',
      'Shobak Castle',
      'Al Jafr',
      'Al Husseiniyah',
      'Al Qweira Road Area',
    ],
    'Aqaba': [
      'Aqaba City',
      'South Beach',
      'Tala Bay',
      'Ayla',
      'Wadi Rum',
      'Rum Village',
      'Disi',
      'Al Quwayrah',
    ],
    'Mafraq': [
      'Mafraq City',
      'Umm Al Jimal',
      'Al Khalidiyah',
      'Al Ruwaished',
      'Al Hosha',
      'Balama',
      'Al Sarhan',
      'Al Safawi',
    ],
    'Jerash': [
      'Jerash City',
      'Jerash Archaeological Site',
      'Souf',
      'Sakib',
      'Dibbeen',
      'Al Kitta',
      'Burma',
      'Al Mastaba',
    ],
    'Ajloun': [
      'Ajloun City',
      'Ajloun Castle',
      'Ajloun Forest',
      'Anjara',
      'Orjan',
      'Rasoun',
      'Ishtafina',
      'Kufranjah',
      'Sakhra',
      'Al Wahadneh',
    ],
  };

  final Set<String> selectedGovernorates = {};
  final Set<String> selectedAreas = {};

  String selectedActivity = 'Moderate';

  void toggleGovernorate(String name) {
    setState(() {
      if (selectedGovernorates.contains(name)) {
        selectedGovernorates.remove(name);

        // Remove selected areas belonging to this governorate.
        selectedAreas.removeAll(governorates[name] ?? []);
      } else {
        selectedGovernorates.add(name);
      }
    });
  }

  void toggleArea(String name) {
    setState(() {
      if (selectedAreas.contains(name)) {
        selectedAreas.remove(name);
      } else {
        selectedAreas.add(name);
      }
    });
  }

  Widget selectionChip({
    required String name,
    required bool selected,
    required VoidCallback onTap,
    bool isArea = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: isArea ? 13 : 16,
          vertical: isArea ? 9 : 11,
        ),
        decoration: BoxDecoration(
          color: selected ? dark : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: selected ? dark : border),
        ),
        child: Text(
          name,
          style: TextStyle(
            color: selected ? Colors.white : dark,
            fontSize: isArea ? 12 : 13,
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
              child: const Icon(Icons.hiking_outlined, color: dark, size: 23),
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
                    style: const TextStyle(color: muted, fontSize: 12),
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
                border: Border.all(color: selected ? dark : border, width: 1.5),
              ),
              child: selected
                  ? const Icon(Icons.check, color: Colors.white, size: 15)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  void finish() {
    // If areas are selected, use those.
    // Otherwise, use the selected governorates.
    final destinations = selectedAreas.isNotEmpty
        ? selectedAreas.toList()
        : selectedGovernorates.toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AllSetScreen(
          selectedInterests: widget.selectedInterests,
          selectedDestinations: destinations,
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const JsBackButton(),
              const SizedBox(height: 16),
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
                  fontFamily: 'CormorantGaramond',
                  color: dark,
                  fontSize: 31,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Choose the places you would love to explore.',
                style: TextStyle(color: muted, fontSize: 12),
              ),

              const SizedBox(height: 22),

              const Text(
                'Choose governorates',
                style: TextStyle(
                  color: dark,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 14),

              Wrap(
                spacing: 8,
                runSpacing: 10,
                children: governorates.keys.map((name) {
                  return selectionChip(
                    name: name,
                    selected: selectedGovernorates.contains(name),
                    onTap: () => toggleGovernorate(name),
                  );
                }).toList(),
              ),

              if (selectedGovernorates.isNotEmpty) ...[
                const SizedBox(height: 26),

                const Text(
                  'Choose areas',
                  style: TextStyle(
                    color: dark,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 7),

                const Text(
                  'Select your favorite areas in each governorate.',
                  style: TextStyle(color: muted, fontSize: 12),
                ),

                const SizedBox(height: 15),

                ...governorates.entries
                    .where((entry) => selectedGovernorates.contains(entry.key))
                    .map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.key,
                              style: const TextStyle(
                                color: accent,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            const SizedBox(height: 10),

                            Wrap(
                              spacing: 8,
                              runSpacing: 9,
                              children: entry.value.map((area) {
                                return selectionChip(
                                  name: area,
                                  isArea: true,
                                  selected: selectedAreas.contains(area),
                                  onTap: () => toggleArea(area),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      );
                    }),
              ],

              const SizedBox(height: 12),

              const Text(
                'What is your activity level?',
                style: TextStyle(
                  color: dark,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 16),

              activityCard('Easy', 'Short, flat walks'),

              activityCard('Moderate', 'Half-day hikes'),

              activityCard('Challenging', 'Full-day trails'),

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
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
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
