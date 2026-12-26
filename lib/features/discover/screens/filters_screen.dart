import 'package:flutter/material.dart';

import '../models/discover_item.dart';
import '../widgets/discover_widgets.dart';
import '../../../core/theme/js_palette.dart';
import '../../../core/widgets/js_components.dart';

class FiltersScreen extends StatefulWidget {
  final String initialActivity;
  final String initialRegion;
  final RangeValues initialPrice;

  const FiltersScreen({
    super.key,
    this.initialActivity = 'All',
    this.initialRegion = 'All',
    this.initialPrice = const RangeValues(0, 100),
  });

  @override
  State<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends State<FiltersScreen> {
  late String activity;
  late String region;
  late RangeValues price;

  @override
  void initState() {
    super.initState();

    activity = widget.initialActivity;
    region = widget.initialRegion;
    price = widget.initialPrice;
  }

  Widget chips(
    List<String> values,
    String selected,
    ValueChanged<String> change,
  ) {
    return Wrap(
      spacing: 7,
      runSpacing: 8,
      children: values.map((value) {
        return ChoiceChip(
          label: Text(_label(context, value)),
          selected: selected == value,
          onSelected: (_) => change(value),
          showCheckmark: false,
          selectedColor: ink,
          backgroundColor: JsPalette.surface,
          labelStyle: TextStyle(
            fontSize: 11,
            color: selected == value ? JsPalette.onPrimary : ink,
          ),
        );
      }).toList(),
    );
  }

  void resetFilters() {
    setState(() {
      activity = 'All';
      region = 'All';
      price = const RangeValues(0, 100);
    });
  }

  void applyFilters() {
    Navigator.pop(context, {
      'activity': activity,
      'region': region,
      'minPrice': price.start.round().toString(),
      'maxPrice': price.end.round().toString(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        17,
        20,
        MediaQuery.of(context).viewInsets.bottom + 25,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: edge,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              // Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('Filters', 'الفلاتر'),
                      style: TextStyle(
                        fontFamily: 'CormorantGaramond',
                        fontWeight: FontWeight.bold,
                        fontSize: 21,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: context.tr('Close', 'إغلاق'),
                    icon: const Icon(Icons.close, size: 19),
                  ),
                ],
              ),

              // Activity
              Text(
                context.tr('ACTIVITY', 'النشاط'),
                style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1),
              ),

              const SizedBox(height: 9),

              chips(
                ['All', for (final c in DiscoverCategory.values) c.nameEn],
                activity,
                (value) {
                  setState(() {
                    activity = value;
                  });
                },
              ),

              const SizedBox(height: 18),

              // Region
              Text(
                context.tr('REGION', 'المنطقة'),
                style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1),
              ),

              const SizedBox(height: 9),

              chips(
                [
                  'All',
                  'Amman',
                  'Ajloun',
                  'Wadi Musa',
                  'Wadi Rum',
                  'Tafilah',
                  'Madaba',
                ],
                region,
                (value) {
                  setState(() {
                    region = value;
                  });
                },
              ),

              const SizedBox(height: 18),

              // Price
              Text(
                context.tr('PRICE', 'السعر'),
                style: TextStyle(color: soft, fontSize: 10, letterSpacing: 1),
              ),

              RangeSlider(
                values: price,
                min: 0,
                max: 100,
                activeColor: clay,
                onChanged: (value) {
                  setState(() {
                    price = value;
                  });
                },
              ),

              Text(
                context.tr('JOD ${price.start.round()} – ${price.end.round()}', '${price.start.round()} – ${price.end.round()} د.أ'),
                style: TextStyle(fontSize: 11, color: soft),
              ),

              const SizedBox(height: 14),

              // Actions
              Row(
                children: [
                  TextButton(
                    onPressed: resetFilters,
                    child: Text(context.tr('Reset', 'إعادة ضبط'), style: TextStyle(color: clay)),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ink,
                        foregroundColor: JsPalette.onPrimary,
                      ),
                      onPressed: applyFilters,
                      child: Text(context.tr('Show places', 'عرض الأماكن')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Display name for a filter value; the value itself stays English.
String _label(BuildContext context, String value) {
  for (final c in DiscoverCategory.values) {
    if (c.nameEn == value) return c.label(context);
  }
  const ar = {
    'All': 'الكل',
    'Hiking': 'المشي',
    'Camping': 'التخييم',
    'Culture': 'الثقافة',
    'Safari': 'سفاري',
    'Food': 'الطعام',
    'Amman': 'عمّان',
    'Ajloun': 'عجلون',
    'Wadi Musa': 'وادي موسى',
    'Wadi Rum': 'وادي رم',
    'Tafilah': 'الطفيلة',
    'Madaba': 'مادبا',
  };
  return context.tr(value, ar[value]);
}
