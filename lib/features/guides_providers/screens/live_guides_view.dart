import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/models/money.dart';
import '../../bookings/screens/private_guide_screen.dart';
import '../../bookings/widgets/booking_widgets.dart';
import '../data/guide_directory.dart';
import '../models/guide_profile.dart';

/// How to check a guide's licence, shown wherever a licence is not verified.
class _LicenceNotice extends StatelessWidget {
  const _LicenceNotice();
  @override
  Widget build(BuildContext context) => JsNotice(
        title: context.tr('Ask to see the licence', 'اطلب رؤية الرخصة'),
        text: context.tr(
          'Before you hire a guide in Jordan, ask for their Ministry of Tourism and Antiquities licence card.',
          'قبل الاستعانة بمرشد في الأردن، اطلب بطاقة رخصة وزارة السياحة والآثار.',
        ),
      );
}

String _ratingText(BuildContext context, GuideProfile g) {
  if (!g.hasRating) return context.tr('No reviews yet', 'لا مراجعات بعد');
  final n = g.reviewCount;
  final count = context.isRtl
      ? arCount(n, one: 'مراجعة واحدة', two: 'مراجعتان', few: 'مراجعات', many: 'مراجعة')
      : '$n ${n == 1 ? 'review' : 'reviews'}';
  return '★ ${g.averageRating.toStringAsFixed(1)} · $count';
}

/// Approved guides from the server.
class LiveGuidesView extends StatefulWidget {
  const LiveGuidesView({super.key, required this.source});
  final GuideSource source;

  @override
  State<LiveGuidesView> createState() => _LiveGuidesViewState();
}

class _LiveGuidesViewState extends State<LiveGuidesView> {
  late Future<List<GuideProfile>> _future = widget.source.guides();
  String? _language;

  Future<void> _reload() async {
    final next = widget.source.guides();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } on Object {
      // The builder shows the error.
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: context.tr('Local guides', 'المرشدون المحليون')),
        body: JsReadableWidth(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: FutureBuilder<List<GuideProfile>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: snap.hasError ? [BackendErrorNotice(error: snap.error!, onRetry: _reload)] : _content(context, snap.data!),
                );
              },
            ),
          ),
        ),
      );

  List<Widget> _content(BuildContext context, List<GuideProfile> all) {
    if (all.isEmpty) return [const NoGuidesYet()];
    final languages = {for (final g in all) ...g.languages}.toList()..sort();
    return [
      if (languages.length > 1) ...[
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final l in [null, ...languages])
            ChoiceChip(
              label: Text(l ?? context.tr('All languages', 'كل اللغات')),
              selected: _language == l,
              onSelected: (_) => setState(() => _language = l),
            ),
        ]),
        const SizedBox(height: 14),
      ],
      for (final g in all)
        if (_language == null || g.languages.contains(_language))
          Padding(padding: const EdgeInsets.only(bottom: 12), child: LiveGuideCard(g, source: widget.source)),
      const SizedBox(height: 8),
      const _LicenceNotice(),
    ];
  }
}

/// Shown until the first guide is approved.
class NoGuidesYet extends StatelessWidget {
  const NoGuidesYet({super.key});
  @override
  Widget build(BuildContext context) => StateMessage(
        icon: Icons.person_search_outlined,
        title: context.tr('No guides yet', 'لا مرشدون بعد'),
        body: context.tr('Profiles appear here once JordanSide approves a guide.', 'تظهر الملفات هنا بعد أن تعتمد JordanSide المرشد.'),
      );
}

class LiveGuideCard extends StatelessWidget {
  const LiveGuideCard(this.guide, {super.key, required this.source});
  final GuideProfile guide;
  final GuideSource source;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final g = guide;
    final headline = g.headline(context);
    return JsCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LiveGuideScreen(guide: g, source: source))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JsAvatar(g.name, size: 52, asset: g.photo),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(bidi(g.name), role: JsText.title),
            if (headline != null) JsLabel(headline, role: JsText.bodyM, color: c.textSecondary, maxLines: 2),
            if (g.regions.isNotEmpty) JsLabel(g.regions.join(' · '), role: JsText.bodyS, color: c.textSecondary),
            if (g.languages.isNotEmpty) JsLabel(g.languages.join(' · '), role: JsText.bodyS, color: c.textSecondary),
            const SizedBox(height: 6),
            JsLabel(_ratingText(context, g), role: JsText.labelM),
            const SizedBox(height: 6),
            _GuideBadges(g),
          ]),
        ),
        JsForwardIcon(color: c.textTertiary),
      ]),
    );
  }
}

class _GuideBadges extends StatelessWidget {
  const _GuideBadges(this.guide);
  final GuideProfile guide;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 6, runSpacing: 6, children: [
        if (guide.isSample) JsBadge(context.tr('Demo profile', 'ملف تجريبي'), tone: JsTone.warning),
        if (guide.isTopGuide)
          JsBadge(context.tr('Top guide', 'مرشد متميّز'), tone: JsTone.brand, icon: Icons.workspace_premium_outlined),
        guide.licenceVerified
            ? JsBadge(context.tr('Licence verified', 'الرخصة مؤكدة'), tone: JsTone.success, icon: Icons.verified_outlined)
            : JsBadge(context.tr('Licence not verified', 'الرخصة غير مؤكدة')),
      ]);
}

/// Profile of one approved guide.
class LiveGuideScreen extends StatefulWidget {
  const LiveGuideScreen({super.key, required this.guide, required this.source});
  final GuideProfile guide;
  final GuideSource source;

  @override
  State<LiveGuideScreen> createState() => _LiveGuideScreenState();
}

class _LiveGuideScreenState extends State<LiveGuideScreen> {
  late Future<List<GuideReview>> _reviews = widget.source.reviews(widget.guide.id);

  Widget _section(String title) =>
      Padding(padding: const EdgeInsets.only(top: 24, bottom: 8), child: JsLabel(title, role: JsText.h3));

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final g = widget.guide;
    final headline = g.headline(context), bio = g.bio(context);
    final price = g.pricePerDayFils;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Guide', 'المرشد')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: () =>
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PrivateGuideScreen(initialProfile: g))),
          child: Text(context.tr('Request this guide', 'اطلب هذا المرشد')),
        ),
      ]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
          Row(children: [
            JsAvatar(g.name, size: 72, asset: g.photo),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                JsLabel(bidi(g.name), role: JsText.h2),
                JsLabel(_ratingText(context, g), role: JsText.labelM, color: c.textSecondary),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          _GuideBadges(g),
          if (headline != null) ...[const SizedBox(height: 14), JsLabel(headline, role: JsText.title)],
          const SizedBox(height: 8),
          JsLabel(bio ?? context.tr('This guide has not written an introduction yet.', 'لم يكتب هذا المرشد تعريفًا بعد.'),
              role: JsText.bodyM, color: c.textSecondary),
          _section(context.tr('Details', 'التفاصيل')),
          if (g.languages.isNotEmpty) JsKeyValue(context.tr('Languages', 'اللغات'), g.languages.join(' · ')),
          if (g.regions.isNotEmpty) JsKeyValue(context.tr('Areas', 'المناطق'), g.regions.join(' · ')),
          if (g.specialities.isNotEmpty) JsKeyValue(context.tr('Specialities', 'التخصصات'), g.specialities.join(' · ')),
          if (g.yearsExperience != null) JsKeyValue(context.tr('Years of experience', 'سنوات الخبرة'), '${g.yearsExperience}'),
          JsKeyValue(context.tr('Price per day', 'السعر لليوم'),
              price == null ? context.tr('Not given', 'غير مذكور') : jodText(context, Jod.fils(price).amount)),
          JsKeyValue(context.tr('Transport', 'المواصلات'),
              g.offersTransport ? context.tr('Offered', 'متوفرة') : context.tr('Not offered', 'غير متوفرة')),
          JsKeyValue(context.tr('Food', 'الطعام'), g.offersFood ? context.tr('Offered', 'متوفر') : context.tr('Not offered', 'غير متوفر'),
              divider: false),
          if (g.photos.isNotEmpty) ...[
            _section(context.tr('Photos', 'الصور')),
            JsHScroll(height: 140, children: [for (final p in g.photos) JsPhoto(p, width: 190, height: 140)]),
          ],
          _section(context.tr('Reviews', 'المراجعات')),
          FutureBuilder<List<GuideReview>>(
            future: _reviews,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
              if (snap.hasError) {
                return BackendErrorNotice(
                  error: snap.error!,
                  onRetry: () => setState(() {
                    _reviews = widget.source.reviews(g.id);
                  }),
                );
              }
              if (snap.data!.isEmpty) {
                return JsLabel(
                  context.tr('No reviews yet. Travellers can review a guide after a completed trip.',
                      'لا مراجعات بعد. يمكن للمسافرين تقييم المرشد بعد انتهاء الرحلة.'),
                  role: JsText.bodyM,
                  color: c.textSecondary,
                );
              }
              return Column(children: [for (final r in snap.data!) _ReviewCard(r)]);
            },
          ),
          if (!g.licenceVerified) ...[const SizedBox(height: 20), const _LicenceNotice()],
        ]),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard(this.review);
  final GuideReview review;

  @override
  Widget build(BuildContext context) {
    final r = review;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: JsCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: JsLabel(context.tr('Traveller', 'مسافر'), role: JsText.labelL)),
            JsLabel('★ ${r.rating}', role: JsText.labelL),
          ]),
          JsLabel('${jsShortDate(context, r.createdAt)} ${r.createdAt.year}', role: JsText.bodyS, color: context.js.textTertiary),
          if (r.comment != null) ...[const SizedBox(height: 6), JsLabel(r.comment!, role: JsText.bodyM)],
        ]),
      ),
    );
  }
}
