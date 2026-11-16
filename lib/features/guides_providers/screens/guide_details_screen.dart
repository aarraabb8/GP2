import 'package:flutter/material.dart';
import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import 'reviews_screen.dart';
import 'transport_screen.dart';
import 'local_food_screen.dart';

class GuideDetailsScreen extends StatefulWidget {
  const GuideDetailsScreen({
    super.key,
    this.guide,
    this.onSeeAllReviews,
    this.onBook,
  });

  final GuideInfo? guide;

  /// Connect these callbacks to your existing C2 and booking routes.
  final VoidCallback? onSeeAllReviews;
  final ValueChanged<DateTime>? onBook;

  @override
  State<GuideDetailsScreen> createState() => _GuideDetailsScreenState();
}

class _GuideDetailsScreenState extends State<GuideDetailsScreen> {
  GuideInfo get guide => widget.guide ?? demoGuides.first;
  static const bg = Color(0xFFF7F5EF);
  static const ink = Color(0xFF292623);
  static const sand = Color(0xFFEEE7DB);
  static const clay = Color(0xFF99513C);
  static const sage = Color(0xFFDCEBDD);
  static const muted = Color(0xFF817A72);
  DateTime month = DateTime(2026, 11);
  DateTime? selected;
  final Set<int> demoAvailable = {3, 4, 7, 10, 11, 14, 17, 18, 21, 24, 25, 28};

  bool available(DateTime day) =>
      day.year == 2026 && day.month == 11 && demoAvailable.contains(day.day);

  String monthName(int m) => const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ][m - 1];

  void changeMonth(int amount) => setState(() {
    month = DateTime(month.year, month.month + amount);
    selected = null;
  });

  void selectDate(DateTime day) {
    if (!available(day)) return;
    setState(() => selected = day);
  }

  void showFullCalendar() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            title: const Text('Guide Availability'),
            backgroundColor: bg,
          ),
          body: StatefulBuilder(
            builder: (context, refresh) {
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'Choose an available date with ${guide.name}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _calendar(onChanged: refresh),
                    const Spacer(),
                    _primaryButton('Confirm date', () {
                      if (selected == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Choose an available date first'),
                          ),
                        );
                        return;
                      }
                      Navigator.pop(context);
                      setState(() {});
                    }),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _primaryButton(String title, VoidCallback action) => SizedBox(
    width: double.infinity,
    height: 52,
    child: ElevatedButton(
      onPressed: action,
      style: ElevatedButton.styleFrom(
        backgroundColor: ink,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      child: Text(
        title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
    ),
  );

  Widget _calendar({void Function(VoidCallback)? onChanged}) {
    final first = DateTime(month.year, month.month, 1);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = first.weekday % 7;
    void update(VoidCallback fn) {
      setState(fn);
      onChanged?.call(() {});
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5DED3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${monthName(month.month)} ${month.year}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _arrow(Icons.chevron_left, () {
                changeMonth(-1);
                onChanged?.call(() {});
              }),
              const SizedBox(width: 8),
              _arrow(Icons.chevron_right, () {
                changeMonth(1);
                onChanged?.call(() {});
              }),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                .map(
                  (e) => Expanded(
                    child: Center(
                      child: Text(
                        e,
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.98,
            ),
            itemCount: offset + days,
            itemBuilder: (_, i) {
              if (i < offset) return const SizedBox();
              final date = DateTime(month.year, month.month, i - offset + 1);
              final active = available(date);
              final chosen =
                  selected != null &&
                  selected!.year == date.year &&
                  selected!.month == date.month &&
                  selected!.day == date.day;
              return InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: active ? () => update(() => selected = date) : null,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: chosen
                        ? ink
                        : active
                        ? sage
                        : const Color(0xFFF3F1EE),
                    borderRadius: BorderRadius.circular(9),
                    border: active && !chosen
                        ? Border.all(color: const Color(0xFFC1D7C3))
                        : null,
                  ),
                  child: Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 12,
                      color: chosen
                          ? Colors.white
                          : active
                          ? const Color(0xFF24563B)
                          : const Color(0xFFA8A39D),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _legend(sage, 'Available'),
              const SizedBox(width: 28),
              _legend(const Color(0xFFF3F1EE), 'Unavailable'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) => Row(
    children: [
      Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 10, color: muted)),
    ],
  );

  Widget _arrow(IconData icon, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(9),
    child: Container(
      width: 31,
      height: 31,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(icon, size: 19),
    ),
  );

  Widget _pill(String label, {Color color = sand, Color textColor = ink}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, color: textColor)),
      );

  Widget _stat(String value, String label) => Expanded(
    child: Container(
      height: 86,
      decoration: BoxDecoration(
        color: sand,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, color: muted)),
        ],
      ),
    ),
  );

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: ink,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 300,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          gpPhoto(guide.image, height: 300),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black26,
                                  Colors.transparent,
                                  Colors.black54,
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 53,
                            left: 20,
                            child: _roundBack(
                              () => Navigator.maybePop(context),
                            ),
                          ),
                          Positioned(
                            top: 53,
                            right: 20,
                            child: _roundBack(
                              () => Navigator.maybePop(context),
                            ),
                          ),
                          Positioned(
                            left: 20,
                            bottom: 18,
                            right: 20,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _pill(
                                      'Verified',
                                      color: const Color(0xFFE3EDDC),
                                      textColor: const Color(0xFF55724A),
                                    ),
                                    const SizedBox(width: 7),
                                    _pill(
                                      'Top Guide',
                                      color: const Color(0xFFF3E2BC),
                                      textColor: clay,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  guide.name,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontFamily: 'Georgia',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  guide == demoGuides.first
                                      ? 'Wadi Musa · Petra'
                                      : guide.location,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _stat(
                                guide == demoGuides.first
                                    ? '4.9'
                                    : guide.rating.toStringAsFixed(1),
                                'Rating',
                              ),
                              const SizedBox(width: 10),
                              _stat('212', 'Trips'),
                              const SizedBox(width: 10),
                              _stat('5', 'Languages'),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _sectionTitle('Speaks'),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final l
                                  in (guide == demoGuides.first
                                          ? 'Arabic · English · French'
                                          : guide.languages)
                                      .split(' · '))
                                _pill(
                                  l,
                                  color: l == 'Arabic' ? ink : sand,
                                  textColor: l == 'Arabic' ? Colors.white : ink,
                                ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          _sectionTitle('Availability'),
                          const Text(
                            'Choose an available date',
                            style: TextStyle(color: muted, fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          _calendar(),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: showFullCalendar,
                            child: const Text(
                              'View full availability calendar',
                              style: TextStyle(color: clay),
                            ),
                          ),
                          if (selected != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                'Selected: ${selected!.day} ${monthName(selected!.month)} ${selected!.year}',
                                style: const TextStyle(
                                  color: Color(0xFF24563B),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          _sectionTitle('Also offers'),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () =>
                                      gpOpen(context, const TransportScreen()),
                                  child: _offer(
                                    Icons.directions_car,
                                    'Transport',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: InkWell(
                                  onTap: () =>
                                      gpOpen(context, const LocalFoodScreen()),
                                  child: _offer(Icons.restaurant, 'Local food'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 23),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Reviews',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextButton(
                                onPressed:
                                    widget.onSeeAllReviews ??
                                    () =>
                                        gpOpen(context, const ReviewsScreen()),
                                child: const Text(
                                  'See all',
                                  style: TextStyle(color: clay),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(17),
                              border: Border.all(
                                color: const Color(0xFFE5DED3),
                              ),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: sand,
                                      child: Text(
                                        'LM',
                                        style: TextStyle(color: clay),
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Lina M.',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'Oct 2026',
                                          style: TextStyle(
                                            color: muted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                SizedBox(height: 12),
                                Text(
                                  '★ 5.0',
                                  style: TextStyle(
                                    color: Color(0xFFB98B46),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'A wonderful experience exploring Petra!',
                                  style: TextStyle(fontSize: 12),
                                ),
                                SizedBox(height: 14),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                14 + MediaQuery.paddingOf(context).bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE8E3D9))),
              ),
              child: Row(
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'From',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'JOD 30',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 21,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: _primaryButton(
                      'Book with ${guide.name.split(' ').first}',
                      () {
                        if (selected == null) {
                          showFullCalendar();
                          return;
                        }
                        if (widget.onBook != null) {
                          widget.onBook!(selected!);
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Selected ${selected!.day}/${selected!.month}/${selected!.year}. Connect booking screen next.',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roundBack(VoidCallback action) => InkWell(
    onTap: action,
    child: const CircleAvatar(
      radius: 21,
      backgroundColor: Colors.black,
      child: Icon(Icons.chevron_left, color: Colors.white),
    ),
  );

  Widget _offer(IconData icon, String title) => Container(
    height: 44,
    decoration: BoxDecoration(
      color: const Color(0xFFEDE0C8),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 15),
        const SizedBox(width: 5),
        Text(
          title,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}
