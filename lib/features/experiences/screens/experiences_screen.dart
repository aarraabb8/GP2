import 'package:flutter/material.dart';

import '../../../core/data/backend.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../discover/screens/search_screen.dart';
import '../../discover/widgets/discover_widgets.dart';
import '../models/experience_data.dart';
import '../widgets/experience_widgets.dart';

/// Experiences list (Figma K4): search, category chips, result count with
/// sort, ablaq cards. Tapping a card opens the add-to-trip sheet.
class ExperiencesScreen extends StatefulWidget {
  const ExperiencesScreen({super.key});

  @override
  State<ExperiencesScreen> createState() => _ExperiencesScreenState();
}

enum _Sort { recommended, priceLow, rating }

class _ExperiencesScreenState extends State<ExperiencesScreen> {
  String category = 'All';
  _Sort sort = _Sort.recommended;

  List<ExperienceData> get _items {
    // These are samples with made-up prices and ratings.
    final list = demoExperiences
        .where((e) => Backend.showsSamples)
        .where((e) => category == 'All' || e.category == category)
        .toList();
    switch (sort) {
      case _Sort.priceLow:
        list.sort((a, b) => a.pricePerPerson.compareTo(b.pricePerPerson));
      case _Sort.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
      case _Sort.recommended:
        break;
    }
    return list;
  }

  String _sortLabel(_Sort s) => switch (s) {
        _Sort.recommended => context.tr('Recommended', 'المقترح'),
        _Sort.priceLow => context.tr('Price: low to high', 'السعر: من الأقل إلى الأعلى'),
        _Sort.rating => context.tr('Top rated', 'الأعلى تقييمًا'),
      };

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final items = _items;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Experiences', 'التجارب')),
      bottomNavigationBar: DiscoverNav(selected: 1, onTap: (_) {}),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          JsSearchBar(
            hint: context.tr('Cooking, hiking, crafts…', 'طبخ، مشي، حِرف…'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SearchScreen()),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: experienceCategories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = experienceCategories[i];
                return JsChip(
                  label: context.tr(cat, experienceAr[cat]),
                  selected: cat == category,
                  onTap: () => setState(() => category = cat),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: JsLabel(
                  context.tr('${items.length} experiences', arCount(items.length, one: 'تجربة واحدة', two: 'تجربتان', few: 'تجارب', many: 'تجربة')),
                  role: JsText.labelL,
                  color: c.textSecondary,
                ),
              ),
              PopupMenuButton<_Sort>(
                initialValue: sort,
                onSelected: (s) => setState(() => sort = s),
                itemBuilder: (_) => [
                  for (final s in _Sort.values)
                    PopupMenuItem(value: s, child: Text(_sortLabel(s))),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      JsLabel(_sortLabel(sort),
                          role: JsText.labelL, color: c.textBrand),
                      Icon(Icons.expand_more, size: 18, color: c.textBrand),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: JsLabel(
                context.tr('No experiences in this category yet.', 'لا توجد تجارب في هذا التصنيف بعد.'),
                role: JsText.bodyM,
                color: c.textSecondary,
                align: TextAlign.center,
              ),
            ),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(JsRadius.lg),
                  border: Border.all(color: c.border),
                ),
                child: ExperienceRow(experience: items[i], index: i),
              ),
            ),
        ],
      ),
    );
  }
}
