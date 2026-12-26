import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../map/data/map_points.dart';
import '../../map/widgets/js_map.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/models/money.dart';
import '../../bookings/widgets/place_trips.dart';
import '../models/live_destination.dart';
import 'category_widgets.dart';

/// Details of a real place from the server. Everything shown is in the
/// record; missing prices and hours say "not verified".
class LiveDestinationView extends StatelessWidget {
  const LiveDestinationView({super.key, required this.item});
  final LiveDestination item;

  void _openUrl(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final summary = item.summaryOf(context);
    final duration = item.durationOf(context);
    final best = context.tr(item.bestTimeEn ?? '', item.bestTimeAr ?? item.bestTimeEn ?? '');
    final tips = context.isRtl && item.tipsAr.isNotEmpty ? item.tipsAr : item.tipsEn;
    const gap = SizedBox(height: 24);
    return PlaceTripsScope(place: item, child: Scaffold(
      backgroundColor: c.canvas,
      body: Column(children: [
        Expanded(
          child: CustomScrollView(slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: c.canvas,
              automaticallyImplyLeading: false,
              leading: const Padding(padding: EdgeInsets.all(6), child: JsBackButton()),
              actions: [SaveButton(item.id, onPhoto: true), const SizedBox(width: 8)],
            ),
            SliverToBoxAdapter(
              child: JsReadableWidth(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (item.photos.isNotEmpty) ...[
                      _PhotoPager(photos: item.photos, onSource: _openUrl),
                      const SizedBox(height: 16),
                    ],
                    Wrap(spacing: 8, runSpacing: 6, children: [
                      JsBadge(item.type.label(context), tone: JsTone.brand, icon: item.type.icon),
                      JsBadge(context.tr('Place', 'مكان')),
                      if (item.isSample) JsBadge(context.tr('Demo data', 'بيانات تجريبية'), tone: JsTone.warning),
                    ]),
                    const SizedBox(height: 10),
                    JsLabel(item.nameOf(context), role: JsText.h1),
                    const SizedBox(height: 8),
                    JsIconLine(Icons.place_outlined, item.locationOf(context)),
                    const SizedBox(height: 16),
                    const PlaceTripsSection(),
                    if (summary.isNotEmpty) ...[const SizedBox(height: 16), JsLabel(summary, role: JsText.title)],
                    const SizedBox(height: 10),
                    JsLabel(item.descriptionOf(context), role: JsText.bodyL, color: c.textSecondary),
                    gap,
                    JsLabel(context.tr('Good to know', 'معلومات مهمة'), role: JsText.h3),
                    if (duration.isNotEmpty) _Fact(Icons.schedule, context.tr('Visit length', 'مدة الزيارة'), duration),
                    if (item.difficulty != null)
                      _Fact(Icons.terrain, context.tr('Difficulty', 'الصعوبة'), item.difficulty!.label(context)),
                    if (best.isNotEmpty) _Fact(Icons.calendar_today_outlined, context.tr('Best time', 'أفضل وقت'), best),
                    _Fact(Icons.door_front_door_outlined, context.tr('Opening hours', 'أوقات العمل'), _hours(context)),
                    gap,
                    JsLabel(context.tr('Tickets', 'التذاكر'), role: JsText.h3),
                    const SizedBox(height: 4),
                    if (item.tickets.isEmpty)
                      JsLabel(context.tr('Ticket prices are not verified yet.', 'أسعار التذاكر غير مؤكدة بعد.'),
                          role: JsText.bodyM, color: c.textSecondary)
                    else
                      for (final t in item.tickets)
                        _PriceRow(context.tr(t.audienceEn, t.audienceAr), _price(context, t.fils), note: t.noteEn),
                    const SizedBox(height: 12),
                    if (item.pricesConfirmed)
                      JsLabel(_checkedOn(context), role: JsText.bodyS, color: c.textTertiary)
                    else
                      JsNotice(
                        tone: JsTone.warning,
                        title: context.tr('Check prices before you go', 'تأكد من الأسعار قبل ذهابك'),
                        text: context.tr('These prices are not confirmed with the site.', 'هذه الأسعار غير مؤكدة من الموقع.'),
                      ),
                    if (item.pricesSource?.startsWith('https://') ?? false)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () => _openUrl(item.pricesSource!),
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: Text(context.tr('Price source', 'مصدر الأسعار')),
                        ),
                      ),
                    if (item.activities.isNotEmpty) ...[
                      gap,
                      JsLabel(context.tr('Things to do', 'أنشطة يمكنك القيام بها'), role: JsText.h3),
                      const SizedBox(height: 8),
                      for (final a in item.activities) _ActivityCard(a),
                    ],
                    if (tips.isNotEmpty) ...[
                      gap,
                      JsLabel(context.tr('Tips', 'نصائح'), role: JsText.h3),
                      const SizedBox(height: 8),
                      for (final t in tips)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(Icons.check, size: 18, color: c.textBrand),
                            const SizedBox(width: 8),
                            Expanded(child: JsLabel(t, role: JsText.bodyM)),
                          ]),
                        ),
                    ],
                    if (item.latitude != null && item.longitude != null) ...[
                      gap,
                      JsLabel(context.tr('On the map', 'على الخريطة'), role: JsText.h3),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(JsRadius.lg),
                        child: SizedBox(
                          height: 200,
                          child: JsMap(
                            // Still: a map that moves would catch the page's scroll.
                            interactive: false,
                            initialCenter: LatLng(item.latitude!, item.longitude!),
                            initialZoom: 11,
                            points: [
                              for (final p in MapPoints.withDestinations([item]))
                                if (p.destination != null) p,
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _openUrl(
                            Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '${item.latitude},${item.longitude}'}).toString()),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: Text(context.tr('Open in maps', 'افتح في الخرائط')),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ]),
        ),
        Container(
          decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
          padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
          child: JsReadableWidth(
            child: const SizedBox(width: double.infinity, child: PlaceTripsButton()),
          ),
        ),
      ]),
    ));
  }

  String _checkedOn(BuildContext context) {
    final d = item.pricesCheckedOn;
    if (d == null) return context.tr('Prices can change.', 'قد تتغير الأسعار.');
    final day = '${jsShortDate(context, d)} ${d.year}';
    return context.tr('Checked on $day. Prices can change.', 'جرى التحقق في $day. قد تتغير الأسعار.');
  }

  String _hours(BuildContext context) {
    if (item.openingHours.isEmpty) return context.tr('Not verified', 'غير مؤكدة');
    return [
      for (final h in item.openingHours)
        '${switch (h.season) {
          'summer' => context.tr('Summer', 'الصيف'),
          'winter' => context.tr('Winter', 'الشتاء'),
          _ => context.tr('Daily', 'يوميًا'),
        }} ${bidi('${h.open} – ${h.close}')}',
    ].join('\n');
  }

  static String _price(BuildContext context, int? fils) => switch (fils) {
        null => context.tr('Not verified', 'غير مؤكد'),
        0 => context.tr('Free', 'مجانًا'),
        _ => jodText(context, Jod.fils(fils).amount),
      };
}

/// Label above its value, so long values wrap instead of being cut.
class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: c.textTertiary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(label, role: JsText.bodyS, color: c.textSecondary),
            JsLabel(value, role: JsText.labelL),
          ]),
        ),
      ]),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow(this.label, this.price, {this.note});
  final String label, price;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(label, role: JsText.bodyM),
            if (note != null) JsLabel(bidi(note!), role: JsText.bodyS, color: c.textTertiary),
          ]),
        ),
        const SizedBox(width: 12),
        JsLabel(price, role: JsText.labelL),
      ]),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard(this.activity);
  final DestinationActivity activity;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final a = activity;
    final m = a.minutes;
    final price = a.priceFils != null ? LiveDestinationView._price(context, a.priceFils) : a.priceNoteEn;
    final facts = [
      if (m != null) m % 60 == 0 ? context.tr('${m ~/ 60} h', '${m ~/ 60} س') : context.tr('$m min', '$m د'),
      if (a.difficulty != null) a.difficulty!.label(context),
      if (price != null) bidi(price),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: JsCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JsLabel(context.tr(a.nameEn, a.nameAr), role: JsText.labelL),
          if (a.descriptionEn.isNotEmpty) ...[
            const SizedBox(height: 4),
            JsLabel(context.tr(a.descriptionEn, a.descriptionAr), role: JsText.bodyM, color: c.textSecondary),
          ],
          if (facts.isNotEmpty) ...[const SizedBox(height: 6), JsLabel(facts, role: JsText.bodyS, color: c.textTertiary)],
        ]),
      ),
    );
  }
}

/// Photos with previous / next buttons and the credit their licence requires.
class _PhotoPager extends StatefulWidget {
  const _PhotoPager({required this.photos, required this.onSource});
  final List<DestinationPhoto> photos;
  final ValueChanged<String> onSource;

  @override
  State<_PhotoPager> createState() => _PhotoPagerState();
}

class _PhotoPagerState extends State<_PhotoPager> {
  int _index = 0;

  void _go(int by) => setState(() => _index = (_index + by) % widget.photos.length);

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final p = widget.photos[_index];
    final many = widget.photos.length > 1;
    final caption = context.tr(p.captionEn ?? '', p.captionAr ?? p.captionEn ?? '');
    final source = p.sourceUrl;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GestureDetector(
        onHorizontalDragEnd: !many
            ? null
            : (d) {
                final v = d.primaryVelocity ?? 0;
                if (v != 0) _go((v < 0) != context.isRtl ? 1 : -1);
              },
        child: JsPhoto(p.url, key: ValueKey(p.url), height: 240, semanticLabel: caption.isEmpty ? null : caption),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (caption.isNotEmpty) JsLabel(caption, role: JsText.labelM),
            if (p.credit != null)
              InkWell(
                onTap: source == null ? null : () => widget.onSource(source),
                child: JsLabel(context.tr('Photo: ${p.credit}', 'الصورة: ${bidi(p.credit!)}'),
                    role: JsText.bodyS, color: source == null ? c.textTertiary : c.textBrand),
              ),
          ]),
        ),
        if (many) ...[
          IconButton(
            tooltip: context.tr('Previous photo', 'الصورة السابقة'),
            onPressed: () => _go(-1),
            icon: Icon(Icons.chevron_left),
          ),
          JsLabel(bidi('${_index + 1}/${widget.photos.length}'), role: JsText.labelM),
          IconButton(
            tooltip: context.tr('Next photo', 'الصورة التالية'),
            onPressed: () => _go(1),
            icon: Icon(Icons.chevron_right),
          ),
        ],
      ]),
    ]);
  }
}
