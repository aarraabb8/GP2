import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../bookings/screens/private_guide_screen.dart';
import '../../bookings/widgets/booking_widgets.dart';
import '../../discover/models/place_data.dart';
import '../audio/story_player.dart';
import '../data/gem_stories.dart';
import 'hidden_gems_screen.dart' show gemName, gemRegion;

/// Hidden Gem detail with audio storytelling (Figma HG2–HG4): photo,
/// description, history, cultural significance, location, audio player and
/// transcript.
class GemStoryScreen extends StatefulWidget {
  const GemStoryScreen({super.key, required this.place, required this.story, this.voice});
  final PlaceData place;
  final GemStory story;
  final StoryVoice? voice;

  @override
  State<GemStoryScreen> createState() => _GemStoryScreenState();
}

class _GemStoryScreenState extends State<GemStoryScreen> {
  StoryPlayer? _player;
  bool? _arabic;

  StoryPlayer _playerFor(BuildContext context) {
    final ar = context.isRtl;
    if (_player == null || _arabic != ar) {
      final old = _player;
      // Dispose after this frame: the old builder still listens until then.
      if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      _arabic = ar;
      _player = StoryPlayer(
        chapters: [for (final c in widget.story.chapters) ar ? c.textAr : c.textEn],
        languageCode: ar ? 'ar' : 'en-US',
        voice: widget.voice,
      );
    }
    return _player!;
  }

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _openMap() async {
    final s = widget.story;
    final q = s.latitude == null ? '${widget.place.name}, ${widget.place.region}, Jordan' : '${s.latitude},${s.longitude}';
    await launchUrl(Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': q}), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final s = widget.story;
    final p = widget.place;
    final player = _playerFor(context);
    return Scaffold(
      backgroundColor: c.canvas,
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 260,
          backgroundColor: c.canvas,
          foregroundColor: Colors.white,
          flexibleSpace: FlexibleSpaceBar(
            background: Image.asset(p.image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => ColoredBox(color: c.oliveTint)),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          sliver: SliverList.list(children: [
            Wrap(spacing: 6, runSpacing: 6, children: [
              StatusPill(context.tr('Hidden Gem', 'جوهرة خفية'), tone: PillTone.brand),
              if (!s.verified) StatusPill(context.tr('Sample — awaiting verification', 'تجريبي — بانتظار التحقق'), tone: PillTone.warning),
            ]),
            const SizedBox(height: 8),
            JsLabel(gemName(context, p), role: JsText.h1),
            Text(gemRegion(context, p), style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
            const SizedBox(height: 16),
            ListenableBuilder(listenable: player, builder: (context, _) => _AudioCard(player: player, story: s)),
            const SizedBox(height: 16),
            _Section(icon: Icons.info_outline, title: context.tr('About this place', 'عن هذا المكان'), body: context.tr(s.aboutEn, s.aboutAr)),
            _Section(icon: Icons.menu_book_outlined, title: context.tr('Historical background', 'الخلفية التاريخية'), body: context.tr(s.historyEn, s.historyAr)),
            _Section(icon: Icons.diversity_3_outlined, title: context.tr('Cultural significance', 'الأهمية الثقافية'), body: context.tr(s.significanceEn, s.significanceAr)),
            const SizedBox(height: 4),
            SectionCard(title: context.tr('Location', 'الموقع'), children: [
              Text(p.region, style: JsType.of(context, JsText.bodyM)),
              if (s.latitude != null)
                Text(context.tr('Approx. ${s.latitude}, ${s.longitude}', 'تقريبًا ${s.latitude}، ${s.longitude}'),
                    style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
              const SizedBox(height: 8),
              OutlinedButton.icon(onPressed: _openMap, icon: const Icon(Icons.map_outlined), label: Text(context.tr('Open in Maps', 'افتح في الخرائط'))),
            ]),
            const SizedBox(height: 12),
            SectionCard(title: context.tr('Transcript', 'النص المكتوب'), children: [
              for (var i = 0; i < s.chapters.length; i++) ...[
                Text('${i + 1} · ${context.tr(s.chapters[i].titleEn, s.chapters[i].titleAr)}', style: JsType.of(context, JsText.labelL)),
                const SizedBox(height: 4),
                Text(context.tr(s.chapters[i].textEn, s.chapters[i].textAr), style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
                const SizedBox(height: 12),
              ],
            ]),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const PrivateGuideScreen())),
              icon: const Icon(Icons.person_search_outlined),
              label: Text(context.tr('Find a guide here', 'ابحث عن مرشد هنا')),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title, body;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 18, color: c.textBrand),
          const SizedBox(width: 8),
          Text(title, style: JsType.of(context, JsText.title)),
        ]),
        const SizedBox(height: 6),
        Text(body, style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
      ]),
    );
  }
}

/// Figma "V3/Audio Player" (Full).
class _AudioCard extends StatelessWidget {
  const _AudioCard({required this.player, required this.story});
  final StoryPlayer player;
  final GemStory story;

  @override
  Widget build(BuildContext context) {
    final ch = story.chapters;
    final i = player.index.clamp(0, ch.length - 1);
    const fg = Colors.white;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: JsColors.olive, borderRadius: BorderRadius.circular(JsRadius.xl)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr('AUDIO STORY · ${ch.length} CHAPTERS', 'حكاية صوتية · ${ch.length} فصول'),
            style: JsType.of(context, JsText.caps, color: JsColors.brass)),
        const SizedBox(height: 4),
        Text(context.tr(ch[i].titleEn, ch[i].titleAr), style: JsType.of(context, JsText.title, color: fg)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: player.progress,
            minHeight: 5,
            backgroundColor: const Color(0x33FFFFFF),
            valueColor: const AlwaysStoppedAnimation(JsColors.brass),
          ),
        ),
        const SizedBox(height: 8),
        // Media controls keep their left-to-right order in Arabic too
        // (Material guidance: playback direction is not mirrored).
        Directionality(textDirection: TextDirection.ltr, child: Row(children: [
          IconButton(
            tooltip: context.tr('Previous chapter', 'الفصل السابق'),
            color: fg,
            onPressed: i > 0 ? player.previous : null,
            icon: const Icon(Icons.skip_previous),
          ),
          IconButton.filled(
            tooltip: player.isPlaying ? context.tr('Pause', 'إيقاف مؤقت') : context.tr('Play', 'تشغيل'),
            style: IconButton.styleFrom(backgroundColor: JsColors.brass, foregroundColor: JsColors.basalt),
            iconSize: 30,
            onPressed: player.toggle,
            icon: Icon(player.isPlaying ? Icons.pause : (player.state == PlayerState.finished ? Icons.replay : Icons.play_arrow)),
          ),
          IconButton(
            tooltip: context.tr('Next chapter', 'الفصل التالي'),
            color: fg,
            onPressed: i < ch.length - 1 ? player.next : null,
            icon: const Icon(Icons.skip_next),
          ),
          const Spacer(),
          Text('${i + 1}/${ch.length}', style: JsType.of(context, JsText.labelM, color: fg)),
        ])),
        if (player.state == PlayerState.unavailable)
          Text(context.tr('No narration voice for this language on this device or browser. Read the transcript below.',
              'لا يوجد صوت سرد لهذه اللغة على هذا الجهاز أو المتصفح. اقرأ النص أدناه.'),
              style: JsType.of(context, JsText.bodyS, color: fg)),
        Text(context.tr('Narrated by your device voice from the transcript.', 'يُروى بصوت جهازك من النص المكتوب.'),
            style: JsType.of(context, JsText.bodyS, color: const Color(0xCCFFFFFF))),
      ]),
    );
  }
}
