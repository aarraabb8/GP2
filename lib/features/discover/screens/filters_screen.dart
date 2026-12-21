import 'package:flutter/material.dart';

import '../models/discover_item.dart';
import '../widgets/discover_widgets.dart';
import '../../../core/theme/js_palette.dart';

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
          label: Text(value),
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
                  const Expanded(
                    child: Text(
                      'Filters',
                      style: TextStyle(
                        fontFamily: 'CormorantGaramond',
                        fontWeight: FontWeight.bold,
                        fontSize: 21,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 19),
                  ),
                ],
              ),

              // Activity
              Text(
                'ACTIVITY',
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
                'REGION',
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
                'PRICE',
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
                'JOD ${price.start.round()} – ${price.end.round()}',
                style: TextStyle(fontSize: 11, color: soft),
              ),

              const SizedBox(height: 14),

              // Actions
              Row(
                children: [
                  TextButton(
                    onPressed: resetFilters,
                    child: Text('Reset', style: TextStyle(color: clay)),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ink,
                        foregroundColor: JsPalette.onPrimary,
                      ),
                      onPressed: applyFilters,
                      child: const Text('Show places'),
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
