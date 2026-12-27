import 'package:flutter/material.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import 'all_set_screen.dart';
import '../../../core/theme/js_palette.dart';

class WhereToScreen extends StatefulWidget {
  final List<String> selectedInterests;

  const WhereToScreen({super.key, this.selectedInterests = const []});

  @override
  State<WhereToScreen> createState() => _WhereToScreenState();
}

/// Arabic names for the governorates and areas above (display only;
/// the English name stays the saved value).
const Map<String, String> placeNameAr = {
  'Amman': 'عمّان',
  'Downtown Amman': 'وسط البلد',
  'Jabal Amman': 'جبل عمّان',
  'Jabal Al Weibdeh': 'جبل اللويبدة',
  'Rainbow Street': 'شارع الرينبو',
  'Abdoun': 'عبدون',
  'Sweifieh': 'الصويفية',
  'Dabouq': 'دابوق',
  'Khalda': 'خلدا',
  'Tla Al Ali': 'تلاع العلي',
  'Shmeisani': 'الشميساني',
  'Marj Al Hamam': 'مرج الحمام',
  'Naour': 'ناعور',
  'Iraq Al Amir': 'عراق الأمير',
  'Sahab': 'سحاب',
  'Al Jizah': 'الجيزة',
  'Al Qastal': 'القسطل',
  'Irbid': 'إربد',
  'Irbid City': 'مدينة إربد',
  'Umm Qais': 'أم قيس',
  'Pella': 'طبقة فحل',
  'Al Ramtha': 'الرمثا',
  'Al Husn': 'الحصن',
  'Bani Kinana': 'بني كنانة',
  'Kufr Asad': 'كفر أسد',
  'Al Mazar Al Shamali': 'المزار الشمالي',
  'Al Koura': 'الكورة',
  'Al Aghwar Al Shamaliyah': 'الأغوار الشمالية',
  'Zarqa': 'الزرقاء',
  'Zarqa City': 'مدينة الزرقاء',
  'Russeifa': 'الرصيفة',
  'Hashemiyah': 'الهاشمية',
  'Azraq': 'الأزرق',
  'Qasr Amra': 'قصر عمرة',
  'Qasr Al Hallabat': 'قصر الحلابات',
  'Dhuleil': 'الضليل',
  'Birayn': 'بيرين',
  'Balqa': 'البلقاء',
  'As Salt': 'السلط',
  'Fuheis': 'الفحيص',
  'Mahis': 'ماحص',
  'Ain Al Basha': 'عين الباشا',
  'Al Arda': 'العارضة',
  'Deir Alla': 'دير علا',
  'South Shuna': 'الشونة الجنوبية',
  'Zai': 'زي',
  'Allan': 'علان',
  'Madaba': 'مادبا',
  'Madaba City': 'مدينة مادبا',
  'Mount Nebo': 'جبل نيبو',
  'Ma\'in': 'ماعين',
  'Ma\'in Hot Springs': 'حمامات ماعين',
  'Mukawir': 'مكاور',
  'Dhiban': 'ذيبان',
  'Libb': 'لب',
  'Faisaliyah': 'الفيصلية',
  'Karak': 'الكرك',
  'Karak City': 'مدينة الكرك',
  'Karak Castle': 'قلعة الكرك',
  'Al Qasr': 'القصر',
  'Al Mazar Al Janoubi': 'المزار الجنوبي',
  'Mutah': 'مؤتة',
  'Ghor Al Safi': 'غور الصافي',
  'Wadi Mujib': 'وادي الموجب',
  'Qatraneh': 'القطرانة',
  'Rabba': 'الربة',
  'Tafilah': 'الطفيلة',
  'Tafilah City': 'مدينة الطفيلة',
  'Dana': 'ضانا',
  'Dana Village': 'قرية ضانا',
  'Busaira': 'بصيرا',
  'Afra': 'عفرا',
  'Al Hasa': 'الحسا',
  'Rashadiyah': 'الرشادية',
  'Qadisiyah': 'القادسية',
  'Ma\'an': 'معان',
  'Ma\'an City': 'مدينة معان',
  'Petra': 'البترا',
  'Wadi Musa': 'وادي موسى',
  'Little Petra': 'البترا الصغيرة',
  'Shobak': 'الشوبك',
  'Shobak Castle': 'قلعة الشوبك',
  'Al Jafr': 'الجفر',
  'Al Husseiniyah': 'الحسينية',
  'Al Qweira Road Area': 'منطقة طريق القويرة',
  'Aqaba': 'العقبة',
  'Aqaba City': 'مدينة العقبة',
  'South Beach': 'الشاطئ الجنوبي',
  'Tala Bay': 'تالا باي',
  'Ayla': 'أيلة',
  'Wadi Rum': 'وادي رم',
  'Rum Village': 'قرية رم',
  'Disi': 'الديسة',
  'Al Quwayrah': 'القويرة',
  'Mafraq': 'المفرق',
  'Mafraq City': 'مدينة المفرق',
  'Umm Al Jimal': 'أم الجمال',
  'Al Khalidiyah': 'الخالدية',
  'Al Ruwaished': 'الرويشد',
  'Al Hosha': 'الحوشا',
  'Balama': 'بلعما',
  'Al Sarhan': 'السرحان',
  'Al Safawi': 'الصفاوي',
  'Jerash': 'جرش',
  'Jerash City': 'مدينة جرش',
  'Jerash Archaeological Site': 'موقع جرش الأثري',
  'Souf': 'سوف',
  'Sakib': 'ساكب',
  'Dibbeen': 'دبين',
  'Al Kitta': 'الكتة',
  'Burma': 'برما',
  'Al Mastaba': 'المصطبة',
  'Ajloun': 'عجلون',
  'Ajloun City': 'مدينة عجلون',
  'Ajloun Castle': 'قلعة عجلون',
  'Ajloun Forest': 'غابات عجلون',
  'Anjara': 'عنجرة',
  'Orjan': 'أورجان',
  'Rasoun': 'راسون',
  'Ishtafina': 'اشتفينا',
  'Kufranjah': 'كفرنجة',
  'Sakhra': 'صخرة',
  'Al Wahadneh': 'الوهادنة',
};

const Map<String, String> _activityAr = {
  'Easy': 'سهل',
  'Moderate': 'متوسط',
  'Challenging': 'صعب',
  'Short, flat walks': 'مسارات قصيرة ومستوية',
  'Half-day hikes': 'مسارات لنصف يوم',
  'Full-day trails': 'مسارات ليوم كامل',
};

class _WhereToScreenState extends State<WhereToScreen> {
  static Color get background => JsPalette.canvas;
  static Color get dark => JsPalette.text;
  static Color get accent => JsPalette.primary;
  static Color get border => JsPalette.border;
  static Color get muted => JsPalette.muted;
  static Color get sand => JsPalette.surfaceAlt;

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
      'Ma\'in',
      'Ma\'in Hot Springs',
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
    'Ma\'an': [
      'Ma\'an City',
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
          color: selected ? dark : JsPalette.surface,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: selected ? dark : border),
        ),
        child: Text(
          context.tr(name, placeNameAr[name]),
          style: TextStyle(
            color: selected ? JsPalette.onPrimary : dark,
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
        constraints: const BoxConstraints(minHeight: 76),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: JsPalette.surface,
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
              decoration: BoxDecoration(
                color: sand,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.hiking_outlined, color: dark, size: 23),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(title, _activityAr[title]),
                    style: TextStyle(
                      color: dark,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(subtitle, _activityAr[subtitle]),
                    style: TextStyle(color: muted, fontSize: 12),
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
                  ? Icon(Icons.check, color: JsPalette.surface, size: 15)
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

              Text(
                context.tr('Where to?', 'إلى أين؟'),
                style: TextStyle(
                  fontFamily: 'CormorantGaramond',
                  color: dark,
                  fontSize: 31,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                context.tr('Choose the places you would love to explore.', 'اختر الأماكن التي تودّ استكشافها.'),
                style: TextStyle(color: muted, fontSize: 12),
              ),

              const SizedBox(height: 22),

              Text(
                context.tr('Choose governorates', 'اختر المحافظات'),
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

                Text(
                  context.tr('Choose areas', 'اختر المناطق'),
                  style: TextStyle(
                    color: dark,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  context.tr('Select your favorite areas in each governorate.', 'حدّد مناطقك المفضلة في كل محافظة.'),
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
                              context.tr(entry.key, placeNameAr[entry.key]),
                              style: TextStyle(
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

              Text(
                context.tr('What is your activity level?', 'ما مستوى نشاطك؟'),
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
                    foregroundColor: JsPalette.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    context.tr('Finish', 'إنهاء'),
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
