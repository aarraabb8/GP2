import 'package:flutter/material.dart';
import '../../../core/widgets/js_components.dart';
import '../data/guide_directory.dart';
import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import 'guide_details_screen.dart';
import 'live_guides_view.dart';
import '../../../core/theme/js_palette.dart';

class GuidesScreen extends StatefulWidget {
  const GuidesScreen({super.key});
  @override
  State<GuidesScreen> createState() => _GuidesScreenState();
}

class _GuidesScreenState extends State<GuidesScreen> {
  String language = 'All';
  bool ranked = true;

  @override
  Widget build(BuildContext context) {
    final live = GuideDirectory.source;
    if (live != null) return LiveGuidesView(source: live);
    final guides = demoGuides
        .where(
          (g) =>
              language == 'All' || g.languages.split(' · ').contains(language),
        )
        .toList();
    if (ranked) guides.sort((a, b) => b.rating.compareTo(a.rating));
    return GpPage(
      title: context.tr('Guides - Petra', 'المرشدون - البترا'),
      children: [
        const DemoGuidesNotice(),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 7,
          children: [
            gpChip(
              context.tr('Top ranked', 'الأعلى تقييمًا'),
              selected: ranked,
              onTap: () => setState(() => ranked = !ranked),
            ),
            ...['All', 'English', 'French', 'Arabic'].map(
              (l) => gpChip(
                context.tr(l, const {'All': 'الكل', 'English': 'الإنجليزية', 'French': 'الفرنسية', 'Arabic': 'العربية'}[l]),
                selected: language == l,
                onTap: () => setState(() => language = l),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (guides.isEmpty)
          Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text(context.tr('No guides found for this language', 'لا يوجد مرشدون بهذه اللغة'))),
          ),
        ...guides.map(
          (g) => InkWell(
            onTap: () => gpOpen(context, GuideDetailsScreen(guide: g)),
            child: Container(
              margin: const EdgeInsets.only(bottom: 11),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: JsPalette.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  gpPhoto(g.image, height: g == demoGuides.first ? 150 : 90),
                  Padding(
                    padding: const EdgeInsets.all(11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        gpText(context.tr(g.name, demoProviderAr[g.name]), weight: FontWeight.bold),
                        const SizedBox(height: 4),
                        gpText(context.tr(g.location, demoProviderAr[g.location]), color: gpSoft, size: 10),
                        const SizedBox(height: 4),
                        gpText(
                          context.tr('DEMO profile · sample rating ${g.rating}', 'ملف تجريبي · تقييم تجريبي ${g.rating}'),
                          color: gpClay,
                          size: 11,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
