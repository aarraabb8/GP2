import 'package:flutter/material.dart';
import '../../bookings/screens/group_trips_screen.dart';
import '../../bookings/screens/private_guide_screen.dart';
import '../../emergency/emergency_screen.dart';
import '../../hidden_gems/screens/hidden_gems_screen.dart';
import '../../suggest_place/suggest_place_screen.dart';
import '../../missions/widgets/mission_entry.dart';
import '../../guides_providers/widgets/local_services_grid.dart';
import '../widgets/discover_widgets.dart';
import 'results_screen.dart';
import 'home_screen.dart';
import 'saved_screen.dart';
import '../../../core/theme/js_palette.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cards = <(String, String, String)>[
      (context.tr('Hiking', 'المشي'), 'assets/images/discover/dana_village.png', 'Hiking'),
      (context.tr('Camping', 'التخييم'), 'assets/images/discover/wadi_rum_camp.png', 'Camping'),
      (context.tr('Culture & heritage', 'الثقافة والتراث'), 'assets/images/discover/petra_siq.png', 'Culture'),
      (context.tr('Desert safari', 'سفاري الصحراء'), 'assets/images/discover/desert_safari.png', 'Safari'),
      (context.tr('Local food', 'الطعام المحلي'), 'assets/images/discover/jordan_food.png', 'Food'),
      // Hidden Gems replaces the Dead Sea category; the Dead Sea remains a
      // destination in search, results and the Passport.
      (context.tr('Hidden Gems', 'الجواهر الخفية'), 'assets/images/redesign/salt_courtyard.jpg', '#hidden_gems'),
    ];

    void open(String term) {
      if (term == '#hidden_gems') {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const HiddenGemsScreen()));
        return;
      }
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
            openDiscoverTab(context, i, current: 1);
          }
        },
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Text(
              context.tr('Explore', 'استكشف'),
              style: TextStyle(
                fontFamily: 'CormorantGaramond',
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
                  color: JsPalette.surface,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search, size: 18, color: soft),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        context.tr('Where to next?', 'إلى أين بعد ذلك؟'),
                        style: TextStyle(fontSize: 12, color: soft),
                      ),
                    ),
                    Icon(Icons.tune, size: 17, color: soft),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),
            _BookingEntries(),
            const SizedBox(height: 14),
            const MissionsEntryCard(),
            const SizedBox(height: 20),
            Text(
              context.tr('Meet local Jordan', 'تعرّف على أهل الأردن'),
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: ink),
            ),
            const SizedBox(height: 10),
            const LocalServicesGrid(),
            const SizedBox(height: 20),
            Text(
              context.tr('Things to do', 'أشياء للقيام بها'),
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: ink),
            ),
            const SizedBox(height: 10),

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
                        PositionedDirectional(
                          start: 9,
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

/// Two booking models + suggest a place + emergency (Figma V3 E1).
class _BookingEntries extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    Widget tile(IconData icon, String title, String sub, Widget page, {bool danger = false}) => Expanded(
          child: Material(
            color: danger ? c.dangerBg : c.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: c.border)),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(icon, color: danger ? c.danger : c.textBrand),
                  const SizedBox(height: 6),
                  JsLabel(title, role: JsText.labelL, maxLines: 1),
                  JsLabel(sub, role: JsText.bodyS, color: c.textSecondary, maxLines: 2),
                ]),
              ),
            ),
          ),
        );
    return Column(children: [
      Row(children: [
        tile(Icons.groups_outlined, context.tr('Group trips', 'رحلات جماعية'), context.tr('Scheduled, seats limited', 'مجدولة بمقاعد محدودة'), const GroupTripsScreen()),
        const SizedBox(width: 10),
        tile(Icons.person_pin_circle_outlined, context.tr('Private guide', 'مرشد خاص'), context.tr('Your date · from JOD 20', 'موعدك · من 20 د.أ'), const PrivateGuideScreen()),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        tile(Icons.add_location_alt_outlined, context.tr('Suggest a place', 'اقترح مكانًا'), context.tr('Know somewhere we miss?', 'تعرف مكانًا فاتنا؟'), const SuggestPlaceScreen()),
        const SizedBox(width: 10),
        tile(Icons.sos_outlined, context.tr('Emergency', 'الطوارئ'), context.tr('911 · Tourist Police', '911 · الشرطة السياحية'), const EmergencyScreen(), danger: true),
      ]),
    ]);
  }
}
