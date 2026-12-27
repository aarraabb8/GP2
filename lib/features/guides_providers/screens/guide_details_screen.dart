import 'package:flutter/material.dart';
import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import 'reviews_screen.dart';
import 'transport_screen.dart';
import 'local_food_screen.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/trip_actions.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/theme/js_palette.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/widgets/v5_kit.dart';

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
  static Color get bg => JsPalette.canvas;
  static Color get ink => JsPalette.text;
  static Color get sand => JsPalette.surfaceAlt;
  static Color get clay => JsPalette.primary;
  static Color get sage => JsPalette.oliveTint;
  static Color get muted => JsPalette.muted;
  DateTime month = DateTime(2026, 11);
  DateTime? selected;
  final Set<int> demoAvailable = {3, 4, 7, 10, 11, 14, 17, 18, 21, 24, 25, 28};

  bool available(DateTime day) =>
      day.year == 2026 && day.month == 11 && demoAvailable.contains(day.day);

  String monthName(int m) => context.isRtl
      ? const ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'][m - 1]
      : const [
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
            title: Text(context.tr('Guide Availability', 'مواعيد المرشد')),
            backgroundColor: bg,
          ),
          body: StatefulBuilder(
            builder: (context, refresh) {
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      context.tr('Choose an available date with ${guide.name}', 'اختر موعدًا متاحًا مع ${guide.name}'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _calendar(onChanged: refresh),
                    const Spacer(),
                    _primaryButton(context.tr('Confirm date', 'تأكيد الموعد'), () {
                      if (selected == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(context.tr('Choose an available date first', 'اختر موعدًا متاحًا أولًا')),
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
        foregroundColor: JsPalette.onPrimary,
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
        color: JsPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: JsPalette.border),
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
                        style: TextStyle(color: muted, fontSize: 12),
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
                        : JsPalette.surfaceAlt,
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
                          ? JsPalette.surface
                          : active
                          ? JsPalette.primary
                          : JsPalette.disabledText,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _legend(sage, context.tr('Available', 'متاح')),
              const SizedBox(width: 28),
              _legend(JsPalette.surfaceAlt, context.tr('Unavailable', 'غير متاح')),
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
      Text(label, style: TextStyle(fontSize: 10, color: muted)),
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

  Widget _pill(String label, {Color? color, Color? textColor}) => _pillBox(label, color ?? sand, textColor ?? ink);

  Widget _pillBox(String label, Color color, Color textColor) =>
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
      constraints: const BoxConstraints(minHeight: 86),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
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
          Text(label, style: TextStyle(fontSize: 12, color: muted)),
        ],
      ),
    ),
  );

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      title,
      style: TextStyle(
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
                          PositionedDirectional(
                            top: 53,
                            start: 20,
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
                                      context.tr('DEMO profile', 'ملف تجريبي'),
                                      color: JsPalette.oliveTint,
                                      textColor: const Color(0xFF55724A),
                                    ),
                                    const SizedBox(width: 7),
                                    _pill(
                                      context.tr('Top Guide', 'مرشد مميز'),
                                      color: JsPalette.warningBg,
                                      textColor: clay,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  context.tr(guide.name, demoProviderAr[guide.name]),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontFamily: 'CormorantGaramond',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  guide == demoGuides.first
                                      ? context.tr('Wadi Musa · Petra', 'وادي موسى · البترا')
                                      : context.tr(guide.location, demoProviderAr[guide.location]),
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
                                context.tr('Rating', 'التقييم'),
                              ),
                              const SizedBox(width: 10),
                              _stat('212', context.tr('Trips', 'الرحلات')),
                              const SizedBox(width: 10),
                              _stat('5', context.tr('Languages', 'اللغات')),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _sectionTitle(context.tr('Speaks', 'يتحدث')),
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
                                  context.tr(l, demoProviderAr[l]),
                                  color: l == 'Arabic' ? ink : sand,
                                  textColor: l == 'Arabic' ? JsPalette.onPrimary : ink,
                                ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          _sectionTitle(context.tr('Availability', 'المواعيد المتاحة')),
                          Text(
                            context.tr('Choose an available date', 'اختر موعدًا متاحًا'),
                            style: TextStyle(color: muted, fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          _calendar(),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: showFullCalendar,
                            child: Text(
                              context.tr('View full availability calendar', 'عرض تقويم المواعيد كاملًا'),
                              style: TextStyle(color: clay),
                            ),
                          ),
                          if (selected != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                context.tr('Selected: ${selected!.day} ${monthName(selected!.month)} ${selected!.year}',
                                    'الموعد المختار: ${selected!.day} ${monthName(selected!.month)} ${selected!.year}'),
                                style: TextStyle(
                                  color: JsPalette.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          _sectionTitle(context.tr('Also offers', 'يقدّم أيضًا')),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () =>
                                      gpOpen(context, const TransportScreen()),
                                  child: _offer(
                                    Icons.directions_car,
                                    context.tr('Transport', 'النقل'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: InkWell(
                                  onTap: () =>
                                      gpOpen(context, const LocalFoodScreen()),
                                  child: _offer(Icons.restaurant, context.tr('Local food', 'الطعام المحلي')),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 23),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                context.tr('Reviews', 'المراجعات'),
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
                                child: Text(
                                  context.tr('See all', 'عرض الكل'),
                                  style: TextStyle(color: clay),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: JsPalette.surface,
                              borderRadius: BorderRadius.circular(17),
                              border: Border.all(
                                color: JsPalette.border,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: sand,
                                      child: Text(
                                        context.tr('LM', 'ل م'),
                                        style: TextStyle(color: clay),
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          context.tr('Lina M.', 'لينا م.'),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          context.tr('Oct 2026', 'أكتوبر 2026'),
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
                                    color: Color(0xFFC59B5F),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  context.tr('A wonderful experience exploring Petra!', 'تجربة رائعة في استكشاف البترا!'),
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
              decoration: BoxDecoration(
                color: JsPalette.surface,
                border: Border(top: BorderSide(color: JsPalette.border)),
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.tr('From', 'يبدأ من'),
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                      SizedBox(height: 4),
                      Text(
                        jodText(context, '${guide.price}'),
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
                      // No booking backend yet: this adds the guide to a
                      // local trip plan, so the label says exactly that.
                      context.tr('Add ${guide.name.split(' ').first} to my trip', 'أضف ${(demoProviderAr[guide.name] ?? guide.name).split(' ').first} إلى رحلتي'),
                      () {
                        if (selected == null) {
                          showFullCalendar();
                          return;
                        }
                        if (widget.onBook != null) {
                          widget.onBook!(selected!);
                          return;
                        }
                        final day = selected!;
                        addToTripWithFeedback(
                          context,
                          kind: TripItemKind.guide,
                          title: context.tr(guide.name, demoProviderAr[guide.name]),
                          pricePerPerson: guide.price,
                          detail:
                              context.tr('Requested date ${day.day}/${day.month}/${day.year}', 'الموعد المطلوب ${day.day}/${day.month}/${day.year}'),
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
      child: JsBackIcon(color: Colors.white, size: 18),
    ),
  );

  Widget _offer(IconData icon, String title) => Container(
    height: 44,
    decoration: BoxDecoration(
      color: JsPalette.surfaceAlt,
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
