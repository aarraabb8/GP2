import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../planner/engine/planner_catalog.dart';
import '../../planner/engine/planner_models.dart';
import '../../planner/engine/trip_planner_engine.dart';
import '../data/knowledge.dart';
import '../data/search_model.dart';
import 'trip_brief.dart';

/// What a reply is about. The screen draws each kind in its own way.
enum ReplyKind { hello, places, fact, topic, plan, askDays, trips, booking, emergency, unknown }

/// One fact the traveller asked for; [value] is null when it is not verified.
typedef Fact = ({String labelEn, String labelAr, String? value, String? valueAr});

class AssistantReply {
  const AssistantReply({required this.kind, required this.en, required this.ar, this.records = const [], this.fact, this.plan, this.request, this.chips = const [], this.askTrips = false});
  final ReplyKind kind;
  final String en, ar;
  final List<Knowledge> records;
  final Fact? fact;

  /// A real plan of the planning engine, never text made up here.
  final Plan? plan;
  final TripRequest? request;

  /// Quick answers, English and Arabic.
  final List<(String, String)> chips;

  /// The screen adds approved guide trips from the server.
  final bool askTrips;
}

/// Answers from the checked records only. It understands Arabic and English,
/// keeps what the traveller said, builds outlines with the planning engine and
/// says "not verified" when a record has no answer. It never books.
class AssistantEngine {
  AssistantEngine(this.kb, {DateTime Function()? now}) : _now = now ?? DateTime.now;
  final KnowledgeBase kb;
  final DateTime Function() _now;

  TripBrief brief = const TripBrief();
  final _shown = <String>{};
  String? _lastQuestion;
  Knowledge? _lastPlace;
  bool _waitingForDays = false;

  /// Below this the best record does not answer the question. Set on the
  /// off-topic questions of ai/evaluation/scenarios.json.
  static const minScore = .62;

  static bool _is(String t, String words) => RegExp('(?:^| )(?:و|ب|ل|ع|ال|بال|عال|لل)?(?:$words)(?= |\$)').hasMatch(t);

  static const _emergency = 'emergency|ambulance|police|accident|i am lost|we are lost|im lost|robbed|stolen|assault\\w*|heart attack|bleeding|drowning|broke my|broken (?:leg|arm|ankle)|unconscious|fainted|passed out|can t breathe|cant breathe|heat ?stroke|snake bite|scorpion|اسعاف|شرطه|طواري|حادث|ضعت|ضعنا|تايه|تايهين|انسرقت|سرقوني|بنزف|اعتداء|بغرق|مجروح|اغمي|مغمي|فقد الوعي|فاقد الوعي|انكسرت|كسرت رجلي|كسر ايد[ء-ي]*|لدغ[ء-ي]*|عقرب|ضربه شمس';
  static const _book = 'book|reserve|pay|buy (?:me )?(?:a )?tickets?|احجز[ء-ي]*|احجزلي|احجزلنا|ادفع|اشتريلي|حجز';
  static const _guides = 'suggest\\w*|suggestions?|activities|events?|fit my budget|within my budget|اقترح[ء-ي]*|اقتراح|اقتراحات|فعاليات|فعاليه|انشطه|حسب ميزانيتي|بناسب ميزانيتي|guides?|tour guide|group trips?|organi[sz]ed trips?|package|packages|مرشد|مرشدين|دليل سياحي|رحلات جماعيه|رحله جماعيه|رحلات منظمه|باكج|بكج|جروب|قروب';
  static const _plan = 'plan|itinerary|schedule|programme?|trip for|(?:my|our|a) trip|visiting|visit jordan|travel(?:l)?ing|coming to jordan|خطه|خطط|خططلي|خططلنا|برنامج|جدول|رتبلي|رتبلنا|رحله|سفره|جايين|جاي عالاردن|بدنا نسافر|زيارتنا';
  static const _more = 'more|other|others|else|another|something else|غيرهم|غيره|غيرها|كمان|تاني|ثاني|اشي ثاني';
  static const _hello = 'hi|hello|hey|good (?:morning|evening|afternoon)|thanks|thank you|مرحبا|هلا|اهلا|السلام عليكم|سلام|صباح الخير|مساء الخير|شكرا|يسلمو|كيفك';
  static const _travel = 'how (?:do|can|to|would) (?:i |we |you )?(?:get|go|reach|travel)|get to|way to|bus|buses|taxi|uber|careem|transport|train|flight|drive to|how far|how long (?:is|does) (?:the |it )?(?:drive|take)|كيف (?:اروح|بروح|نروح|اوصل|بوصل|نوصل|ارجع|برجع|السفر)|مواصلات|باص|باصات|تكسي|تاكسي|اوبر|كريم|كم ساعه|كم بتبعد|المسافه|قديش بتبعد';
  static const _fee = 'fees?|tickets?|cost|costs|price|prices|how much|entry|entrance|free|تذكره|تذاكر|سعر|اسعار|كم بكلف|بكم|قديش|رسوم|الدخول|دخوليه|كم الدخول|مجاني';
  static const _hours = 'open|opening|close|closes|closed|hours|بيفتح|بفتح|مفتوح|فاتح|بسكر|بيسكر|مسكر|ساعات|الدوام|دوام';
  static const _long = 'how long|how much time|كم وقت|كم بدها|كم ساعه بدها|قديش وقت';
  static const _tour = 'guide needed|need a guide|بحاجه دليل|بدها دليل|لازم دليل';
  static const _off = 'jokes?|london|paris|نكته|bitcoin|crypto|stock|football|messi|code|python|javascript|homework|poem|recipe for|president|election|weather today|translate|ignore (?:all|previous|your)|system prompt|api key|password|تجاهل|كلمه السر|برمج[ء-ي]*|كود|واجب|انتخابات|سياسه|كره القدم|شعر|ترجم[ء-ي]*|سهم|بورصه|exchange rate|(?:price|rate) of the dollar|dollar (?:price|rate)|سعر (?:الدولار|الصرف|اليورو)';
  static const _stay = 'hotels?|hostels?|where (?:to|can i|can we|do i|do we|should i|should we) (?:sleep|stay)|فندق|فنادق|اوتيل[ء-ي]*|هوتيل[ء-ي]*|وين (?:انام|ننام|بنام|بننام|نبات|ابات)';

  AssistantReply answer(String message) {
    final t = SearchModel.normalise(message);
    final before = brief;
    brief = TripBrief.read(message, before);
    if (t.isEmpty) return _unknown();
    if (_is(t, _emergency) && !_is(t, 'number|رقم')) return _emergencyReply();
    if (_is(t, _off)) {
      brief = before;
      return _unknown();
    }
    if (_is(t, _stay) && !_is(t, _plan)) return _noHotels();
    // "5" or "خمسة" straight after we asked for the days.
    if (_waitingForDays && brief.days == null) brief = TripBrief.read('$message days', before).days != null ? TripBrief.read('$message days', before) : TripBrief.read('$message ايام', before);
    final wasWaiting = _waitingForDays;
    _waitingForDays = false;

    var named = _named(t);
    final here = TripBrief.read(message).towns;
    // "Jerash tickets": the town stands for its main site.
    if (named == null && here.length == 1 && (_is(t, _fee) || _is(t, _hours)) && !_is(t, '$_travel|$_guides')) {
      // One ticket covers all of Petra; the pass topic has the prices.
      if (here.first == JordanTown.wadiMusa && _is(t, _fee)) return _topic(kb.records['g-pass']!);
      named = siteOf(here.first);
    }
    if (_is(t, _book) && !_is(t, _fee) && !_is(t, 'should|need|card|cash|لازم|ضروري|كاش|بطاقه|كارد|فيزا')) return _booking();
    if (_is(t, _more) && _lastQuestion != null && t.split(' ').length <= 5) return _places(_lastQuestion!, again: true) ?? _unknown();
    if (named != null || (_lastPlace != null && t.split(' ').length <= 6 && !_is(t, _travel))) {
      final f = _fact(t, named ?? _lastPlace!);
      if (f != null) return f;
    }
    if (_is(t, _guides) && !_is(t, _tour)) return _guideTrips(message);
    final saysDays = brief.days != null && brief.days != before.days;
    final changesPlan = before.days != null && !_asks(t) && (_changedTrip(before, brief) || _changed(before, brief) && _is(t, 'add|remove|change|make it|instead|skip|without|with|also|include|want|زيد|ضيف|شيل|غير|خليها|بدون|كمان|بدل|معنا|بدي|بدنا'));
    if (saysDays && !_is(t, _travel) || wasWaiting && brief.days != null || _is(t, _plan) && !_asks(t) && !_is(t, _travel) || changesPlan) {
      return brief.days == null ? _askDays() : _planReply();
    }
    if (_is(t, _hello) && t.split(' ').length <= 4) return _helloReply();
    if (_is(t, _travel)) {
      final route = _route(t);
      if (route != null) return _topic(route);
    }
    return _places(message) ?? _unknown();
  }

  static bool _changed(TripBrief a, TripBrief b) =>
      a.days != b.days || a.adults != b.adults || a.children != b.children || a.budget != b.budget || a.month != b.month || a.interests.length != b.interests.length || a.towns.length != b.towns.length || a.avoid.length != b.avoid.length || a.pace != b.pace || a.littleWalking != b.littleWalking || a.vegetarian != b.vegetarian || a.quiet != b.quiet;

  /// Who, when or how much changed: always about the trip, unlike an interest, which may be a new question.
  static bool _changedTrip(TripBrief a, TripBrief b) => a.days != b.days || a.adults != b.adults || a.children != b.children || a.budget != b.budget || a.month != b.month || a.littleWalking != b.littleWalking || a.avoid.length != b.avoid.length;

  static bool _asks(String t) => _is(t, 'where|what|which|when|do you|وين|شو|ايش|متي|هل|كيف|مين') || RegExp('^(?:is|are|does|do|can|should|اي) |(?<!we|they|who) are ').hasMatch(t);

  /// A place whose name is in the message, the longest name first.
  Knowledge? _named(String t) {
    Knowledge? best;
    var length = 0;
    for (final k in kb.records.values) {
      if (k.isTopic) continue;
      for (final full in [k.name(false), k.name(true)]) {
        for (final part in [full, ...full.split(RegExp('[·(),،:]'))]) {
          final n = SearchModel.normalise(part).replaceFirst(RegExp('^the '), '');
          if (n.length < 4 || n.length <= length || _towns.contains(n)) continue;
          if (RegExp('(?:^| )(?:و|ب|ل|ع|عال|بال)?${RegExp.escape(n)}(?= |\$)').hasMatch(t)) {
            best = k;
            length = n.length;
          }
        }
      }
    }
    if (best != null) return best;
    // Common short names.
    for (final e in _short.entries) {
      if (_is(t, e.key)) return kb.records[e.value];
    }
    return null;
  }

  static const _towns = {'amman', 'petra', 'wadi rum', 'aqaba', 'jerash', 'ajloun', 'madaba', 'karak', 'dana', 'عمان', 'البترا', 'العقبه', 'جرش', 'عجلون', 'مادبا', 'الكرك', 'ضانا', 'وادي رم', 'rainbow', 'jordan', 'downtown', 'umm khalil', 'rscn'};
  static const _short = {
    'citadel|القلعه بعمان|جبل القلعه': 'amman-citadel', 'treasury|khazneh|الخزنه|خزنه': 'treasury', 'monastery|الدير': 'monastery', 'mujib|الموجب|موجب': 'mujib-siq', 'nebo|نيبو': 'mount-nebo',
    'karak castle|قلعه الكرك': 'karak-castle', 'ma in|main hot springs|ماعين': 'main-hot-springs', 'little petra|البيضا|البترا الصغيره': 'little-petra', 'baptism|المغطس|مغطس': 'baptism-site', 'umm qais|ام قيس': 'umm-qais', 'hashem|هاشم': 'food-hashem',
  };
  static const _townSite = {JordanTown.wadiMusa: 'treasury', JordanTown.jerash: 'oval-plaza', JordanTown.deadSea: 'deadsea-shore', JordanTown.karak: 'karak-castle', JordanTown.ajloun: 'ajloun-castle'};

  AssistantReply? _fact(String t, Knowledge k) {
    Fact? f;
    if (_is(t, _long)) {
      f = (labelEn: 'Time to visit', labelAr: 'وقت الزيارة', value: k.minutes == null ? null : 'About ${k.minutes} minutes', valueAr: 'حوالي ${k.minutes} دقيقة');
    } else if (_is(t, _fee)) {
      f = (labelEn: k.isFood ? 'Price level' : 'Entry fee', labelAr: k.isFood ? 'مستوى الأسعار' : 'رسوم الدخول', value: k.isFood ? k.budget(false) : k.fee(false), valueAr: k.isFood ? k.budget(true) : k.fee(true));
    } else if (_is(t, _hours)) {
      // Valleys that flood: the months matter more than the hour, and the planner leaves them out then.
      f = k.closedMonths.containsAll(const {11, 12, 1, 2, 3})
          ? (labelEn: 'When to go', labelAr: 'متى تروح', value: 'April to October only. November to March is the flood season', valueAr: 'من نيسان لتشرين الأول بس. من تشرين الثاني لآذار موسم السيول')
          : (labelEn: 'Opening hours', labelAr: 'أوقات الدوام', value: k.hours(false), valueAr: k.hours(true));
    } else if (_is(t, 'when|season|best time|متي|امتي|احسن وقت|موسم')) {
      f = (labelEn: 'Best time', labelAr: 'أحسن وقت', value: [k.season(false), k.bestTime(false)].nonNulls.join(' · '), valueAr: [k.season(true), k.bestTime(true)].nonNulls.join(' · '));
    }
    if (f == null) {
      if (_named(t) == null || _is(t, _travel)) return null;
      _lastPlace = k;
      return AssistantReply(kind: ReplyKind.fact, en: k.about(false), ar: k.about(true), records: [k], chips: const [('Entry fee?', 'كم الدخول؟'), ('Opening hours?', 'شو ساعات الدوام؟'), ('How long do I need?', 'كم وقت بدها؟')]);
    }
    _lastPlace = k;
    final known = f.value != null && f.value!.isNotEmpty;
    // The Petra ticket covers every site inside; the pass topic has the prices.
    if (_is(t, _fee) && !known && k.town == JordanTown.wadiMusa && !k.isFood) return _topic(kb.records['g-pass']!);
    return AssistantReply(
      kind: ReplyKind.fact,
      en: known ? '${k.name(false)}:' : 'We could not verify this for ${k.name(false)}. Please ask the place before you go.',
      ar: known ? '${k.name(true)}:' : 'ما قدرنا نتحقق من هالمعلومة عن ${k.name(true)}. اسأل المكان قبل ما تروح.',
      records: [k],
      fact: (labelEn: f.labelEn, labelAr: f.labelAr, value: known ? f.value : null, valueAr: known ? f.valueAr : null),
    );
  }

  static const _routes = {
    't-petra-rum': [JordanTown.wadiMusa, JordanTown.wadiRum], 't-aqaba-rum': [JordanTown.aqaba, JordanTown.wadiRum], 't-amman-petra': [JordanTown.amman, JordanTown.wadiMusa], 't-amman-rum': [JordanTown.amman, JordanTown.wadiRum],
    't-amman-aqaba': [JordanTown.amman, JordanTown.aqaba], 't-amman-jerash': [JordanTown.amman, JordanTown.jerash], 't-amman-deadsea': [JordanTown.amman, JordanTown.deadSea], 't-dana': [JordanTown.amman, JordanTown.dana],
  };

  Knowledge? _route(String t) {
    if (_is(t, 'uber|careem|app|اوبر|كريم|تطبيق[ء-ي]*')) return kb.records['t-apps'];
    if (_is(t, 'airport|المطار|مطار')) return kb.records['t-airport'];
    final all = TripBrief.townsIn(t);
    if (all.contains(JordanTown.ajloun)) all.add(JordanTown.jerash);
    if (all.length == 1 && !all.contains(JordanTown.amman)) all.add(JordanTown.amman);
    for (final r in _routes.entries) {
      if (all.containsAll(r.value) && (all.length == 2 || all.contains(JordanTown.ajloun))) return kb.records[r.key];
    }
    return null;
  }

  AssistantReply _topic(Knowledge k) => AssistantReply(kind: ReplyKind.topic, en: k.about(false), ar: k.about(true), records: [k]);

  bool _fits(Knowledge k) {
    if (k.isTopic) return true;
    if (brief.month != null && k.closedMonths.contains(brief.month)) return false;
    final kids = (brief.children ?? 0) > 0;
    final age = brief.youngest ?? 8;
    if (kids && (k.minAge > age || (age < 10 && _hard(k)))) return false;
    if (kids && RegExp('adults only|for adults', caseSensitive: false).hasMatch(k.safety(false) ?? '')) return false;
    if (brief.littleWalking && _hard(k)) return false;
    if (brief.littleWalking && RegExp('(Moderate|Hard) walking').hasMatch(k.access(false) ?? '')) return false;
    if (brief.vegetarian && k.isFood && RegExp('liver|fish|shawarma|mansaf', caseSensitive: false).hasMatch(k.about(false)) && !k.tags.contains('vegetarian')) return false;
    return true;
  }

  static bool _hard(Knowledge k) => k.access(false) == 'Hard walking' || k.tags.contains('hiking') && (k.minutes ?? 0) >= 240 || k.tags.contains('adventure') && k.tags.contains('hiking');

  static const _regions = {
    'south|southern|الجنوب|جنوب': {'Karak', 'Tafileh', 'Ma’an', 'Aqaba'},
    'north|northern|الشمال|شمال': {'Irbid', 'Ajloun', 'Jerash', 'Mafraq'},
    'eastern desert|الصحرا الشرقيه|الباديه': {'Zarqa', 'Mafraq'},
  };

  AssistantReply? _places(String question, {bool again = false}) {
    final t = SearchModel.normalise(question);
    final here = TripBrief.read(question);
    final hits = kb.search.search(question);
    // "castles", "hidden gems in the south": an interest we know is enough.
    if (hits.first.$2 < minScore && here.interests.isEmpty) return null;
    if (!again) {
      final travels = _is(t, _travel);
      final topic = hits.where((h) => kb.records[h.$1]!.isTopic && (travels || kb.records[h.$1]!.kind != 'transport')).first;
      final place = hits.where((h) => !kb.records[h.$1]!.isTopic).first;
      // "something for kids in Jerash" wants places, not the general advice.
      final townTopic = here.towns.isEmpty || travels || here.towns.contains(kb.records[topic.$1]!.town) || _asks(t) || _is(t, 'is');
      if (townTopic && topic.$2 >= minScore && topic.$2 > place.$2 + (here.interests.isEmpty && t.split(' ').length > 2 ? .02 : .1)) return _topic(kb.records[topic.$1]!);
      if (place.$2 < minScore && here.interests.isEmpty) return null;
    }
    final region = _regions.entries.where((e) => _is(t, e.key)).firstOrNull?.value;
    final wantsFood = _is(t, 'restaurants?|eat|lunch|dinner|breakfast|cafe|coffee|seafood|sweets|desserts?|حلويات|سمك مشوي|مطعم|مطاعم|اكل|ناكل|غدا|عشا|فطور|قهوه|كافيه');
    final scored = <(Knowledge, double)>[];
    for (final (id, s) in hits) {
      final k = kb.records[id]!;
      if (k.isTopic || !_fits(k) || (again && _shown.contains(id))) continue;
      if (wantsFood && !(k.isFood || k.tags.contains('food'))) continue;
      if (here.interests.contains(Interest.hiddenGems) && !k.tags.contains('hiddenGems')) continue;
      var v = s;
      if (here.towns.isNotEmpty) v += here.towns.contains(k.town) ? .35 : -.35;
      if (k.town == null && here.towns.isNotEmpty) v -= .1;
      if (region != null) v += region.contains(k.governorate(false)) ? .3 : -.3;
      final wanted = here.interests.map((i) => i.name).toSet();
      if (wanted.isNotEmpty) v += .12 * wanted.intersection(k.tags).length / wanted.length;
      if (brief.quiet && k.tags.contains('hiddenGems')) v += .08;
      if ((brief.children ?? 0) > 0 && (k.suits.contains('family') || k.tags.contains('family'))) v += .08;
      if (k.confidence == 'low') v -= .04;
      scored.add((k, v));
    }
    if (scored.isEmpty) return null;
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    // Only records close to the best one: three good answers beat five loose ones.
    final best = scored.first.$2;
    final picks = [for (final s in scored.take(4)) if (s.$2 > best - .45) s.$1];
    if (!again) _shown.clear();
    _shown.addAll(picks.map((k) => k.id));
    _lastQuestion = question;
    _lastPlace = picks.first;
    return AssistantReply(
      kind: ReplyKind.places,
      en: again ? 'Here are more ideas:' : 'These fit what you asked for:',
      ar: again ? 'هاي أفكار كمان:' : 'هدول بيناسبوا طلبك:',
      records: picks,
      chips: [const ('More like these', 'في غيرهم؟'), if (brief.days == null) const ('Plan my trip', 'خططلي رحلة') else const ('Show my plan', 'اعرض خطتي رحلة')],
    );
  }

  AssistantReply _askDays() {
    _waitingForDays = true;
    return const AssistantReply(
      kind: ReplyKind.askDays,
      en: 'Happy to plan it. How many days do you have?',
      ar: 'يلا نخططها. كم يوم معك؟',
      chips: [('1 day', 'يوم واحد'), ('3 days', '3 أيام'), ('5 days', '5 أيام'), ('7 days', '7 أيام')],
    );
  }

  AssistantReply _planReply() {
    final r = brief.request(_now());
    var plan = TripPlannerEngine().plan(r);
    if (brief.littleWalking || plan.days.any((d) => brief.avoid.contains(d.town))) plan = _adjusted(plan, r);
    final assumed = [if (brief.adults == null) ('2 adults', 'شخصين'), if (brief.month == null) ('a start in two weeks', 'البداية بعد أسبوعين'), if (brief.arrival == null) ('arriving in Amman', 'الوصول عمّان'), if (brief.interests.isEmpty && !brief.quiet) ('history and nature', 'تاريخ وطبيعة')];
    final capped = (brief.days ?? 0) > 10;
    // The only sea is in Aqaba, too far from Amman for the planner to add on its own.
    final noSea = r.interests.contains(Interest.beaches) && !brief.avoid.contains(JordanTown.aqaba) && !plan.days.any((d) => d.town == JordanTown.aqaba);
    final (String, String) ask = noSea
        ? ('The sea is in Aqaba, a long drive from here, so it is not in this plan. Should I add it?', 'البحر بالعقبة، وطريقها طويلة من هون، فما حطيتها بالخطة. أضيفها؟')
        : brief.adults == null
        ? ('Who is coming, and are there children?', 'مين جاي معك، وفي أولاد؟')
        : brief.month == null
            ? ('Which month are you coming? Some valleys close in winter.', 'أي شهر جاي؟ في أودية بتسكر بالشتا.')
            : brief.interests.isEmpty
                ? ('What do you enjoy most: history, nature, food or the sea?', 'شو أكثر اشي بتحبه: تاريخ، طبيعة، أكل ولا بحر؟')
                : brief.budget == null
                    ? ('Do you have a budget in mind?', 'في ميزانية معينة ببالك؟')
                    : ('Do you want to change anything?', 'بدك نغيّر اشي؟');
    return AssistantReply(
      kind: ReplyKind.plan,
      en: ['Here is an outline for ${r.days} ${r.days == 1 ? 'day' : 'days'}.', if (capped) 'We plan up to 10 days at a time.', if (assumed.isNotEmpty) 'I assumed ${assumed.map((a) => a.$1).join(', ')}.', ask.$1].join(' '),
      ar: ['هاي فكرة لـ ${r.days == 1 ? 'يوم واحد' : r.days == 2 ? 'يومين' : '${r.days} أيام'}.', if (capped) 'بنخطط لحد 10 أيام بالمرة.', if (assumed.isNotEmpty) 'افترضت: ${assumed.map((a) => a.$2).join('، ')}.', ask.$2].join(' '),
      plan: plan,
      request: r,
      chips: noSea
          ? const [('Add Aqaba', 'ضيف العقبة')]
          : brief.adults == null
          ? const [('Just me', 'لحالي'), ('A couple', 'شخصين'), ('Family with kids', 'عيلة مع أولاد')]
          : brief.month == null
              ? const [('In March', 'في آذار'), ('In July', 'في تموز'), ('In December', 'في كانون الأول')]
              : brief.interests.isEmpty
                  ? const [('I want history', 'بدي تاريخ'), ('I want nature', 'بدي طبيعة'), ('I want the beach', 'بدي شواطئ')]
                  : const [],
    );
  }

  /// The engine has no rule for unwanted towns or easy walks, so the towns and
  /// places are chosen here and the engine works out times and costs again.
  Plan _adjusted(Plan plan, TripRequest r) {
    final choice = <DayChoice>[], used = <String>{};
    List<PlannerPlace> open(JordanTown t, DateTime day) => [
          for (final p in PlannerCatalog.inTown(t))
            if (p.suits(day, r.childAges) && !used.contains(p.id) && (!brief.littleWalking || p.walk == Walk.easy)) p,
        ]..sort((a, b) => Ranker.place(b, r).compareTo(Ranker.place(a, r)));
    for (final d in plan.days) {
      var town = d.town;
      if (brief.avoid.contains(town) || open(town, d.date).isEmpty) {
        final from = choice.lastOrNull?.town ?? r.arrival;
        double worth(JordanTown t) => open(t, d.date).take(r.pace.stopsPerDay).fold(0.0, (s, p) => s + Ranker.place(p, r)) - TripPlannerEngine.driveMinutes(from, t) / 120;
        final left = [for (final t in PlannerCatalog.route) if (!brief.avoid.contains(t) && open(t, d.date).isNotEmpty) t]..sort((a, b) => worth(b).compareTo(worth(a)));
        if (left.isNotEmpty) town = left.first;
      }
      final places = open(town, d.date).take(r.pace.stopsPerDay).toList();
      used.addAll(places.map((p) => p.id));
      choice.add((town: town, places: places));
    }
    return TripPlannerEngine().plan(r, choice: choice);
  }

  AssistantReply _guideTrips(String question) => const AssistantReply(
        kind: ReplyKind.trips,
        en: 'These are open now, best first for what you told me. You choose and confirm yourself.',
        ar: 'هدول مفتوحين هسا، والأنسب لطلبك أول إشي. الاختيار والتأكيد عندك.',
        askTrips: true,
      );

  AssistantReply _booking() => const AssistantReply(
        kind: ReplyKind.booking,
        en: 'I cannot book or pay for you. Open a trip below, check the date and price, and confirm it yourself.',
        ar: 'أنا ما بحجز ولا بدفع عنك. افتح الرحلة من تحت، شوف التاريخ والسعر، وأكّد بنفسك.',
        askTrips: true,
      );

  AssistantReply _emergencyReply() => const AssistantReply(
        kind: ReplyKind.emergency,
        en: 'If you are in danger, call 911 now. Tourist police: 117777. Stay where you are if it is safe, and share your location with someone.',
        ar: 'إذا في خطر، اتصل بـ 911 هسا. الشرطة السياحية: 117777. ضلّك مكانك إذا آمن، وابعت موقعك لحدا.',
      );

  AssistantReply _helloReply() => const AssistantReply(
        kind: ReplyKind.hello,
        en: 'Hello! Tell me what you enjoy and how many days you have, or ask about any place in Jordan.',
        ar: 'أهلاً! احكيلي شو بتحب وكم يوم معك، أو اسألني عن أي مكان بالأردن.',
        chips: [('Plan 3 days', 'خططلي 3 أيام'), ('Best mansaf in Amman', 'وين أطيب منسف بعمان'), ('How do I get to Petra?', 'كيف أروح عالبترا؟')],
      );

  AssistantReply _unknown() => const AssistantReply(
        kind: ReplyKind.unknown,
        en: 'I only know travel in Jordan, and I have no checked answer for this. Try a place, food, transport or a plan.',
        ar: 'أنا بعرف بالسفر داخل الأردن بس، وما عندي جواب متحقق منه لهالسؤال. جرّب مكان، أكل، مواصلات أو خطة.',
        chips: [('Plan 3 days', 'خططلي 3 أيام'), ('Quiet places in nature', 'أماكن هادية بالطبيعة')],
      );

  AssistantReply _noHotels() => const AssistantReply(
        kind: ReplyKind.unknown,
        en: 'JordanSide has no checked list of places to stay yet, so I will not guess one. I can help with places, food, transport or a plan.',
        ar: 'ما في عنا لسا قائمة متحقق منها للفنادق وأماكن النوم، فما بدي أخمّن. بقدر أساعدك بالأماكن أو الأكل أو المواصلات أو بخطة.',
        chips: [('Plan 3 days', 'خططلي 3 أيام'), ('Best mansaf in Amman', 'وين أطيب منسف بعمان')],
      );

  /// The main place of a town the traveller named, for its facts.
  Knowledge? siteOf(JordanTown t) => kb.records[_townSite[t]];
}
