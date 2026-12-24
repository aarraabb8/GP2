import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../data/discover_store.dart';
import '../models/discover_item.dart';
import '../screens/place_details_screen.dart';
import 'discover_widgets.dart';

/// Opens the details of a place or activity. The page underneath stays
/// mounted, so Back returns to the same category, search and scroll position.
void openDiscoverItem(BuildContext context, DiscoverItem item) {
  // Drop search focus first: a focused field takes focus again on Back,
  // which reopens the keyboard and scrolls the list away from its position.
  FocusManager.instance.primaryFocus?.unfocus();
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PlaceDetailsScreen(place: item)));
}

/// Horizontal category filter: All + every [DiscoverCategory].
///
/// It only reports the choice through [onSelected]; it never navigates.
/// The selected chip scrolls into view.
class DiscoverCategoryBar extends StatefulWidget {
  const DiscoverCategoryBar({
    super.key,
    required this.selected,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
  });

  /// Null means All.
  final DiscoverCategory? selected;
  final ValueChanged<DiscoverCategory?> onSelected;
  final EdgeInsetsGeometry padding;

  /// Bar height for the current text size.
  static double heightOf(BuildContext context) =>
      math.max(40, MediaQuery.textScalerOf(context).scale(20) + 20);

  @override
  State<DiscoverCategoryBar> createState() => _DiscoverCategoryBarState();
}

class _DiscoverCategoryBarState extends State<DiscoverCategoryBar> {
  final _keys = {for (final c in <DiscoverCategory?>[null, ...DiscoverCategory.values]) c: GlobalKey()};

  @override
  void didUpdateWidget(DiscoverCategoryBar old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = mounted ? _keys[widget.selected]!.currentContext?.findRenderObject() : null;
      if (box == null) return;
      // Only this row moves; the page must not scroll with it.
      Scrollable.of(_keys[widget.selected]!.currentContext!).position.ensureVisible(
            box,
            alignment: 0.5,
            duration: _duration(context, 250),
            curve: Curves.easeOut,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: DiscoverCategoryBar.heightOf(context),
      child: ScrollConfiguration(
        // Lets a mouse drag the row on web and desktop too.
        behavior: ScrollConfiguration.of(context).copyWith(
          scrollbars: false,
          dragDevices: PointerDeviceKind.values.toSet(),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: widget.padding,
          child: Row(children: [
            for (final (i, c) in _keys.keys.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              _CategoryChip(
                key: _keys[c],
                label: c?.label(context) ?? context.tr('All', 'الكل'),
                icon: c?.icon ?? Icons.apps,
                selected: c == widget.selected,
                onTap: () => widget.onSelected(c),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

Duration _duration(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context) ? const Duration(milliseconds: 1) : Duration(milliseconds: ms);

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({super.key, required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final fg = selected ? c.textOnBrand : c.textPrimary;
    final time = _duration(context, 200);
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: time,
        curve: Curves.easeOut,
        height: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: selected ? c.primary : c.surface,
          borderRadius: BorderRadius.circular(JsRadius.pill),
          border: Border.all(color: selected ? c.primary : c.border),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                AnimatedSwitcher(
                  duration: time,
                  child: Icon(selected ? Icons.check : icon, key: ValueKey(selected), size: 16, color: selected ? fg : c.textBrand),
                ),
                const SizedBox(width: 6),
                Text(label, maxLines: 1, style: JsType.of(context, JsText.labelM, color: fg)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades its child in again whenever [value] changes.
class FadeOnChange extends StatefulWidget {
  const FadeOnChange({super.key, required this.value, required this.builder});
  final Object? value;
  final Widget Function(BuildContext context, Animation<double> opacity) builder;

  @override
  State<FadeOnChange> createState() => _FadeOnChangeState();
}

class _FadeOnChangeState extends State<FadeOnChange> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);
  late final _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

  @override
  void didUpdateWidget(FadeOnChange old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !MediaQuery.disableAnimationsOf(context)) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _opacity.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _opacity);
}

/// The record's own photo, or its category icon when the app has none.
class DiscoverThumb extends StatelessWidget {
  const DiscoverThumb(this.item, {super.key, this.width, this.height, this.radius = JsRadius.lg, this.iconSize = 32});
  final DiscoverItem item;
  final double? width, height;
  final double radius, iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    if (item.hasPhoto) return JsPhoto(item.image, width: width, height: height, radius: radius);
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(radius)),
      child: Icon(item.type.icon, size: iconSize, color: c.textBrand),
    );
  }
}

/// Heart button backed by the saved-places store.
class SaveButton extends StatelessWidget {
  const SaveButton(this.id, {super.key, this.onPhoto = false});
  final String id;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: DiscoverStore.instance,
        builder: (context, _) {
          final c = context.js;
          final saved = DiscoverStore.instance.isSaved(id);
          return IconButton(
            tooltip: saved ? context.tr('Remove from saved', 'إزالة من المحفوظات') : context.tr('Save', 'حفظ'),
            onPressed: () => toggleSaved(context, id),
            style: onPhoto ? IconButton.styleFrom(backgroundColor: c.surface) : null,
            icon: Icon(saved ? Icons.favorite : Icons.favorite_border, size: 20, color: saved ? c.textBrand : c.textSecondary),
          );
        },
      );
}

/// Result card for a place or activity.
class DiscoverCard extends StatelessWidget {
  const DiscoverCard({super.key, required this.item, this.onTap});
  final DiscoverItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final cost = item.demoCostJod;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: JsCard(
        onTap: onTap ?? () => openDiscoverItem(context, item),
        padding: const EdgeInsets.all(10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DiscoverThumb(item, width: 92, height: 104),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              JsBadge(item.type.label(context), tone: JsTone.brand, icon: item.type.icon),
              const SizedBox(height: 6),
              JsLabel(item.nameOf(context), role: JsText.labelL, maxLines: 2),
              const SizedBox(height: 2),
              JsLabel(item.locationOf(context), role: JsText.bodyS, color: c.textSecondary, maxLines: 1),
              const SizedBox(height: 6),
              Wrap(spacing: 10, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
                if (item.isDemo)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.star, size: 14, color: c.accent),
                    const SizedBox(width: 3),
                    Flexible(child: JsLabel('${item.rating} ${context.tr('demo', 'تجريبي')}', role: JsText.labelM)),
                  ]),
                if (item.durationOf(context).isNotEmpty) JsLabel(item.durationOf(context), role: JsText.bodyS, color: c.textSecondary),
                if (item.difficulty != null && item.isActivity)
                  JsLabel(item.difficulty!.label(context), role: JsText.bodyS, color: c.textSecondary),
                if (cost != null && cost > 0)
                  JsLabel('${jodText(context, '$cost')} ${context.tr('demo', 'تجريبي')}', role: JsText.labelM),
              ]),
            ]),
          ),
          SaveButton(item.id),
        ]),
      ),
    );
  }
}

/// Count of results plus the reminder that figures are samples.
class DiscoverResultsHeader extends StatelessWidget {
  const DiscoverResultsHeader({super.key, required this.items, required this.category});
  final List<DiscoverItem> items;
  final DiscoverCategory? category;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JsLabel(category?.label(context) ?? context.tr('All places & activities', 'كل الأماكن والأنشطة'), role: JsText.h3),
        const SizedBox(height: 2),
        Semantics(liveRegion: true, child: JsLabel(discoverCount(context, items.length), role: JsText.labelM, color: c.textSecondary)),
        if (items.any((i) => i.isDemo)) ...[
          const SizedBox(height: 4),
          JsLabel(
            context.tr('Cards with a demo rating are demo data: their ratings, costs and times are samples, not reviews or official prices.',
                'البطاقات ذات التقييم التجريبي بيانات تجريبية: تقييماتها وتكاليفها وأوقاتها أمثلة وليست مراجعات أو أسعارًا رسمية.'),
            role: JsText.bodyS,
            color: c.textTertiary,
          ),
        ],
      ]),
    );
  }
}

String discoverCount(BuildContext context, int n) => context.isRtl
    ? arCount(n, one: 'نتيجة واحدة', two: 'نتيجتان', few: 'نتائج', many: 'نتيجة')
    : '$n ${n == 1 ? 'result' : 'results'}';

/// Shown when a category or search has no records.
class DiscoverEmpty extends StatelessWidget {
  const DiscoverEmpty({super.key, required this.category, this.query = '', this.onClearSearch, this.onShowAll});
  final DiscoverCategory? category;
  final String query;
  final VoidCallback? onClearSearch, onShowAll;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final q = query.trim();
    final cat = category?.label(context);
    final title = q.isEmpty
        ? context.tr('Nothing here yet', 'لا شيء هنا بعد')
        : context.tr('No matches for “${bidi(q)}”', 'لا نتائج عن «${bidi(q)}»');
    final text = q.isEmpty
        ? context.tr('No places or activities in ${cat ?? 'this list'} so far. Try another category.',
            'لا أماكن أو أنشطة في ${cat ?? 'هذه القائمة'} حتى الآن. جرّب فئة أخرى.')
        : cat == null
            ? context.tr('Check the spelling or try a town name.', 'تأكد من الكتابة أو جرّب اسم مدينة.')
            : context.tr('You are searching in $cat only.', 'أنت تبحث في $cat فقط.');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: c.oliveTint, shape: BoxShape.circle),
          child: Icon(q.isEmpty ? (category?.icon ?? Icons.explore_outlined) : Icons.search_off, color: c.textBrand, size: 28),
        ),
        const SizedBox(height: 14),
        JsLabel(title, role: JsText.title, align: TextAlign.center),
        const SizedBox(height: 4),
        JsLabel(text, role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
        const SizedBox(height: 14),
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          if (q.isNotEmpty && onClearSearch != null)
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: onClearSearch,
              child: Text(context.tr('Clear search', 'امسح البحث')),
            ),
          if (category != null && onShowAll != null)
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: onShowAll,
              child: Text(q.isEmpty ? context.tr('Show all', 'اعرض الكل') : context.tr('Search all categories', 'ابحث في كل الفئات')),
            ),
        ]),
      ]),
    );
  }
}

/// Loading and load-failure states of the Explore records.
class DiscoverLoading extends StatelessWidget {
  const DiscoverLoading({super.key, required this.failed});
  final bool failed;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: failed
            ? JsNotice(
                tone: JsTone.danger,
                title: context.tr('Places could not be loaded', 'تعذّر تحميل الأماكن'),
                action: context.tr('Try again', 'حاول مجددًا'),
                onAction: DiscoverCatalogStore.instance.ensureLoaded,
              )
            : const Center(child: CircularProgressIndicator()),
      );
}

/// Row of shortcuts that DO open another page. Drawn as cards with a forward
/// arrow so they are not mistaken for category filters.
class DiscoverShortcuts extends StatelessWidget {
  const DiscoverShortcuts({super.key, required this.items, this.compact = false});

  /// One scrolling row of text links, for pages with little room.
  final bool compact;
  final List<(IconData, String, VoidCallback)> items;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    if (compact) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (icon, label, onTap) in items)
            InkWell(
              borderRadius: BorderRadius.circular(JsRadius.lg),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(0, 10, 16, 10),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: 16, color: c.textBrand),
                  const SizedBox(width: 5),
                  JsLabel(label, role: JsText.labelM, color: c.textBrand),
                ]),
              ),
            ),
        ]),
      );
    }
    return LayoutBuilder(builder: (context, box) {
      final cols = box.maxWidth >= 560 ? 4 : 2;
      final w = (box.maxWidth - 8 * (cols - 1)) / cols;
      return Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (icon, label, onTap) in items)
          SizedBox(
            width: w,
            child: JsCard(
              onTap: onTap,
              radius: JsRadius.lg,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(children: [
                Icon(icon, size: 18, color: c.textBrand),
                const SizedBox(width: 8),
                Expanded(child: JsLabel(label, role: JsText.labelM, maxLines: 1)),
                JsForwardIcon(size: 16, color: c.textTertiary),
              ]),
            ),
          ),
      ]);
    });
  }
}
