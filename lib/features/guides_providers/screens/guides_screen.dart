import 'package:flutter/material.dart';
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
      title: 'Guides - Petra',
      children: [
        const DemoGuidesNotice(),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 7,
          children: [
            gpChip(
              'Top ranked',
              selected: ranked,
              onTap: () => setState(() => ranked = !ranked),
            ),
            ...['All', 'English', 'French', 'Arabic'].map(
              (l) => gpChip(
                l,
                selected: language == l,
                onTap: () => setState(() => language = l),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (guides.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('No guides found for this language')),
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
                        gpText(g.name, weight: FontWeight.bold),
                        const SizedBox(height: 4),
                        gpText(g.location, color: gpSoft, size: 10),
                        const SizedBox(height: 4),
                        gpText(
                          'DEMO profile · sample rating ${g.rating}',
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
