import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../cooks/data/cook_store.dart';
import '../../cooks/screens/cook_screens.dart';
import '../../cooks/widgets.dart';
import '../models/provider_data.dart';
import 'guide_details_screen.dart';

/// Guides and home cooks together (Figma V5 · X11). DEMO ONLY: with a server
/// the guides list opens instead, because there are no real cooks yet.
class LocalsScreen extends StatefulWidget {
  const LocalsScreen({super.key});

  @override
  State<LocalsScreen> createState() => _LocalsScreenState();
}

class _LocalsScreenState extends State<LocalsScreen> {
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    CookStore.instance.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final labels = [context.tr('All', 'الكل'), context.tr('Guides', 'المرشدين'), context.tr('Home cooks', 'طبخ بيتي')];
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Locals', 'أهل البلد')),
      body: JsReadableWidth(
        child: ListenableBuilder(
          listenable: CookStore.instance,
          builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < 3; i++) JsChip(label: labels[i], selected: _filter == i, onTap: () => setState(() => _filter = i)),
            ]),
            const SizedBox(height: 12),
            JsNotice(tone: JsTone.warning, title: context.tr('Sample people, not checked', 'أشخاص تجريبيين، غير مُتحقَّق منهم')),
            if (_filter != 2) ...[
              const SizedBox(height: 18),
              JsSectionHeader(title: labels[1]),
              const SizedBox(height: 8),
              for (final g in demoGuides)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: JsCard(
                    onTap: () => cookPush<void>(context, GuideDetailsScreen(guide: g)),
                    child: Row(children: [
                      JsAvatar(context.tr(g.name, demoProviderAr[g.name]), size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          JsLabel(context.tr(g.name, demoProviderAr[g.name]), role: JsText.title),
                          JsLabel(context.tr(g.location, demoProviderAr[g.location]), role: JsText.bodyS, color: c.textSecondary),
                          JsLabel(context.tr(g.languages, demoProviderAr[g.languages]), role: JsText.bodyS, color: c.textTertiary),
                        ]),
                      ),
                      Icon(Icons.chevron_right, color: c.textTertiary),
                    ]),
                  ),
                ),
            ],
            if (_filter != 1) ...[
              const SizedBox(height: 18),
              JsSectionHeader(title: labels[2]),
              const SizedBox(height: 8),
              for (final k in CookStore.instance.cooks)
                Padding(padding: const EdgeInsets.only(bottom: 10), child: CookTile(cook: k, onTap: () => cookPush<void>(context, CookScreen(cookId: k.id)))),
            ],
          ]),
        ),
      ),
    );
  }
}
