import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../planner/engine/planner_models.dart';
import '../data/search_model.dart';

/// What the traveller has told us so far. Read from plain Arabic or English;
/// anything not said stays null, and is never guessed silently.
class TripBrief {
  const TripBrief({
    this.days, this.adults, this.children, this.youngest, this.budget, this.month, this.interests = const {}, this.towns = const {}, this.avoid = const {},
    this.arrival, this.pace, this.vegetarian = false, this.noCar = false, this.littleWalking = false, this.quiet = false, this.foreigner = false,
  });

  final int? days, adults, children, youngest, month;
  final double? budget;
  final Set<Interest> interests;
  final Set<JordanTown> towns;

  /// Towns the traveller does not want.
  final Set<JordanTown> avoid;
  final JordanTown? arrival;
  final Pace? pace;
  final bool vegetarian, noCar, littleWalking, quiet, foreigner;

  bool get isEmpty =>
      days == null && adults == null && children == null && budget == null && month == null && interests.isEmpty && towns.isEmpty && arrival == null && pace == null && !vegetarian && !noCar && !littleWalking && !quiet;

  static const _numbers = {
    'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
    'واحد': 1, 'وحده': 1, 'اثنين': 2, 'تنين': 2, 'ثنين': 2, 'ثلاث': 3, 'ثلاثه': 3, 'تلات': 3, 'تلت': 3, 'ثلث': 3, 'اربع': 4, 'اربعه': 4, 'خمس': 5, 'خمسه': 5, 'ست': 6, 'سته': 6, 'سبع': 7, 'سبعه': 7,
    'ثمان': 8, 'ثماني': 8, 'ثمانيه': 8, 'تمن': 8, 'تسع': 9, 'تسعه': 9, 'عشر': 10, 'عشره': 10,
  };
  static final _num = '(\\d+|${(_numbers.keys.toList()..sort((a, b) => b.length - a.length)).join('|')})';
  static int? _value(String? s) => s == null ? null : int.tryParse(s) ?? _numbers[s];

  static const _towns = {
    JordanTown.amman: 'amman|عمان',
    JordanTown.madaba: 'madaba|nebo|مادبا|نيبو',
    JordanTown.jerash: 'jerash|gerasa|جرش',
    JordanTown.ajloun: 'ajloun|ajlun|عجلون',
    JordanTown.deadSea: 'dead sea|البحر الميت|بحر الميت|بحر ميت',
    JordanTown.karak: 'karak|kerak|الكرك|كرك',
    JordanTown.dana: 'dana|ضانا',
    JordanTown.wadiMusa: 'petra|wadi musa|البترا|البتراء|بترا|وادي موسي',
    JordanTown.wadiRum: 'wadi rum|rum|وادي رم|رم',
    JordanTown.aqaba: 'aqaba|red sea|العقبه|عقبه',
  };
  static const _interests = {
    Interest.history: 'histor\\w*|ruins?|archaeolog\\w*|roman|ancient|castles?|تاريخ|تاريخيه|اثار|اثري|اثريه|قلاع|قلعه|روماني[ء-ي]*',
    Interest.nature: 'nature|forests?|green|wildlife|طبيعه|الطبيعه|غابه|غابات|اشجار',
    Interest.hiking: 'hik\\w+|trek\\w*|trails?|adventur\\w*|canyon\\w*|هايكنج|هايكينج|مسير|مسارات|مغامره|مغامرات|المشي بالطبيعه',
    Interest.food: 'food|foodie|eat\\w*|restaurants?|cuisine|cooking|dishes|اكل|الاكل|طعام|مطاعم|طبخ|ناكل|اكلات',
    Interest.culture: 'cultur\\w*|traditions?|locals?|crafts?|museums?|ثقافه|تراث|عادات|متاحف|حرف|اهل البلد',
    Interest.desert: 'desert|bedouins?|dunes?|camels?|صحرا|الصحرا|صحراء|بدو|كثبان|جمال',
    Interest.hiddenGems: 'hidden|off the beaten|unknown|less known|secret|undiscovered|مش معروف[ء-ي]*|غير معروف[ء-ي]*|مخفي[ء-ي]*|جواهر',
    Interest.beaches: 'beach\\w*|(?<!dead )(?<!the dead )sea(?! level)|snorkel\\w*|div(?:e|ing)|swim\\w*|شاطي|شواطي|و?(?:ال)?بحر(?! ?(?:ال)?ميت)|سباحه|غوص|سنوركل',
    Interest.photography: 'photo\\w*|instagram|تصوير|صور|نتصور',
    Interest.relaxation: 'relax\\w*|spa|calm|chill|unwind|استرخاء|راحه|نرتاح|هدوء|رايق[ء-ي]*|استجمام',
  };
  static const _months = [
    'january|jan|كانون الثاني|يناير', 'february|feb|شباط|فبراير', 'march|اذار|مارس', 'april|نيسان|ابريل', 'in may|ايار|مايو', 'june|حزيران|يونيو',
    'july|تموز|يوليو', 'august|اب القادم|شهر اب|اغسطس', 'september|sept|ايلول|سبتمبر', 'october|oct|تشرين الاول|اكتوبر', 'november|nov|تشرين الثاني|نوفمبر', 'december|dec|كانون الاول|ديسمبر',
  ];

  static RegExp _any(String words, {bool prefixes = false}) => RegExp('(?:^| )${prefixes ? '(?:و|ب|ل|ع|عال|بال|لل|وال|ال|من|بوادي )?' : ''}(?:$words)(?= |\$)');
  static bool _has(String t, String words) => _any(words, prefixes: true).hasMatch(t);

  /// Every town named in [message], whatever its role.
  static Set<JordanTown> townsIn(String message) {
    final t = SearchModel.normalise(message);
    return {for (final e in _towns.entries) if (_has(t, e.value)) e.key};
  }

  /// Adds what [message] says to [before]. New values replace old ones.
  static TripBrief read(String message, [TripBrief before = const TripBrief()]) {
    // "1,000" and "2.5" lose their marks in normalise(); join thousands first.
    final t = SearchModel.normalise(message.replaceAllMapped(RegExp(r'(\d)[,،](\d{3})\b'), (m) => '${m[1]}${m[2]}'));
    String? g(String p, [int i = 1]) => RegExp('(?:^| )(?:و|ل|ب)?$p(?= |\$)').firstMatch(t)?.group(i);

    int? days = _value(g('$_num (?:full )?(?:days?|يوم|ايام|تيام|nights?|ليالي|ليله)'));
    if (days == null && _has(t, 'يومين|ليلتين')) days = 2;
    if (days == null && _has(t, 'weekend|ويكند|نهايه الاسبوع')) days = 2;
    if (days == null) {
      final weeks = _value(g('$_num (?:weeks?|اسابيع)')) ?? (_has(t, 'اسبوعين') ? 2 : _has(t, 'a week|one week|اسبوع') ? 1 : null);
      if (weeks != null) days = weeks * 7;
    }
    if (days == null && _has(t, 'day trip|one day|for a day|for the day|يوم واحد|ليوم|نهار')) days = 1;

    int? adults = _value(g('$_num (?:adults?|people|persons?|friends|of us|pax|كبار|بالغين|اشخاص|شخص|انفار)'));
    adults ??= _value(g('(?:we are|احنا|نحنا) $_num'));
    if (adults == null && _has(t, 'شخصين|نفرين|me and my (?:wife|husband|partner|girlfriend|boyfriend|friend)|my (?:wife|husband|partner|fiancee?|girlfriend|boyfriend)|couple|honeymoon|انا ومرتي|انا وزوجتي|انا وزوجي|مرتي|زوجتي|زوجي|خطيبتي|خطيبي|شهر عسل|عرسان')) adults = 2;
    if (adults == null && _has(t, 'alone|solo|by myself|just me|لحالي|لوحدي|لحالها')) adults = 1;

    int? children = _value(g('$_num (?:kids?|children|child|toddlers?|اطفال|طفل|اولاد|ولاد|صغار)'));
    if (children == null && _has(t, 'طفلين|ولدين')) children = 2;
    if (children == null && _has(t, 'my (?:son|daughter|kid|child|baby|toddler)|with a (?:toddler|baby|child|kid)|ابني|بنتي|طفل|طفلي')) children = 1;
    if (children == null && _has(t, 'kids|children|اطفال|اولاد|ولاد|اولادي|ولادي')) children = before.children ?? 2;
    if (_has(t, 'no (?:kids|children)|without (?:kids|children)|بدون اطفال|بدون اولاد|ما معنا اولاد')) children = 0;
    int? youngest = _value(g('(?:aged?|عمره|عمرها|عمرهم|اعمارهم|عمر) $_num')) ?? _value(g('$_num (?:years? old|yo|year old|سنين|سنوات|سنه)'));
    if (youngest != null && youngest > 17) youngest = null;
    if (youngest != null) children ??= before.children ?? 1;
    if (children != null && children > 0 && adults == null && before.adults == null && _has(t, 'we|our|us|family|احنا|عيله|عائله|مرتي|اولادنا')) adults = 2;

    double? budget;
    final money = RegExp(r'(?:^| )(\d{2,5}) ?(jod|jd|jds|dinars?|dinar|دينار|دنانير|ليره|usd|dollars?|دولار|euros?|eur|يورو)(?= |$)').firstMatch(t) ?? RegExp(r'(?:^| )(?:budget|ميزانيتي|ميزانيتنا|ميزانيه|معي|معنا)(?: is| of| about| حوالي| تقريبا)? (\d{2,5})(?= |$)').firstMatch(t);
    if (money != null) {
      budget = double.parse(money[1]!);
      final unit = money.groupCount > 1 ? money[2]! : 'jod';
      if (RegExp('usd|dollar|دولار').hasMatch(unit)) budget *= .709; // the dinar's fixed rate
      if (RegExp('eur|يورو').hasMatch(unit)) budget = null; // rate moves; ask instead
    }

    int? month;
    for (var i = 0; i < 12; i++) {
      if (_has(t, _months[i])) month = i + 1;
    }
    // "بشهر 10", "month 10".
    final number = RegExp(r'(?:شهر|month) (1[0-2]|[1-9])(?= |$)').firstMatch(t);
    if (number != null) month ??= int.parse(number[1]!);
    if (_has(t, 'ramadan|رمضان')) month ??= 2;

    final towns = {for (final e in _towns.entries) if (_has(t, e.value)) e.key};
    final skip = {for (final e in _towns.entries) if (RegExp('(?:not|skip|without|no|except|remove|drop|شيل|الغي|احذف|بدون|بلا|ما بدي|مش|غير|الا) (?:ال|على |ل)?(?:${e.value})(?= |\$)').hasMatch(t)) e.key};
    JordanTown? arrival;
    for (final e in _towns.entries) {
      if (RegExp('(?:^| )(?:from|staying in|based in|arriv\\w+ (?:in|at)|land\\w* in|start\\w* (?:in|from)|من|ساكن ب|ساكنين ب|نازل ب|بوصل|بنوصل|واصل) ?(?:على |ل|ع|ب)?(?:${e.value})(?= |\$)').hasMatch(t)) arrival = e.key;
    }
    // "How do I get from Amman to Petra": Amman is the start, not a wish.
    if (arrival != null && towns.length > 1) towns.remove(arrival);
    if (arrival != null && arrival != JordanTown.aqaba) arrival = JordanTown.amman; // the planner starts in one of two towns

    final interests = {for (final e in _interests.entries) if (_has(t, e.value)) e.key};
    final dislikes = {for (final e in _interests.entries) if (RegExp('(?:not|no|hate|don t like|dont like|avoid|ما بحب|ما بنحب|بدون|مش|بلا) (?:\\w+ )?(?:ال)?(?:${e.value})(?= |\$)').hasMatch(t)) e.key};
    interests.removeAll(dislikes);

    final quiet = _has(t, 'crowds?|crowded|quiet|زحمه|زحمة|ازدحام|هادي|هاديه|رايق');
    final littleWalking = _has(t, 'wheelchair|little walking|not walk|cant walk|cannot walk|can t walk|less walking|elderly|old parents|bad knee|knees?|seniors?|grandm\\w+|grandp\\w+|pregnant|كرسي متحرك|مشي قليل|ما بقدر امشي|ما بتقدر تمشي|ما بمشي|ما بتمشي|كبار بالعمر|كبير بالعمر|كبيره بالعمر|كبار السن|ستي|سيدي|حامل|ركب[ء-ي]*|بدون مشي');

    return TripBrief(
      days: days?.clamp(1, 30) ?? before.days,
      adults: adults?.clamp(1, 40) ?? before.adults,
      children: children?.clamp(0, 20) ?? before.children,
      youngest: youngest ?? before.youngest,
      budget: budget ?? before.budget,
      month: month ?? before.month,
      interests: {...before.interests, ...interests}..removeAll(dislikes),
      towns: {...before.towns, ...towns}..removeAll(skip),
      avoid: {...before.avoid, ...skip}..removeAll(towns.difference(skip)),
      arrival: arrival ?? before.arrival,
      pace: littleWalking || _has(t, 'relaxed|slow|easy pace|رايقه|بدون استعجال|على مهل')
          ? Pace.relaxed
          : _has(t, 'busy|packed|as much as possible|اكبر عدد|كل اشي')
              ? Pace.busy
              : before.pace,
      vegetarian: before.vegetarian || _has(t, 'vegetarian|vegan|نباتي|نباتيه|نباتيين'),
      noCar: before.noCar || _has(t, 'no car|without a car|without car|public transport|don t drive|dont drive|can t drive|ما معي سياره|ما معنا سياره|بدون سياره|مواصلات عامه'),
      littleWalking: before.littleWalking || littleWalking,
      quiet: before.quiet || quiet,
    );
  }

  /// The request for the planning engine, with the values used for what was not said.
  TripRequest request(DateTime today) {
    var start = DateTime(today.year, today.month, today.day).add(const Duration(days: 14));
    if (month != null && month != start.month) {
      start = DateTime(month! < today.month || (month == today.month && today.day > 20) ? today.year + 1 : today.year, month!, 10);
    }
    final people = adults ?? 2, kids = children ?? 0;
    return TripRequest(
      startDate: start,
      days: (days ?? 3).clamp(1, 10),
      arrival: arrival ?? JordanTown.amman,
      adults: people.clamp(1, 12),
      childAges: List.filled(kids.clamp(0, 8), youngest ?? 8),
      interests: {...interests, if (quiet) Interest.hiddenGems, if (interests.isEmpty) ...[Interest.history, Interest.nature]},
      budgetTotalJod: budget,
      vegetarian: vegetarian,
      pace: pace ?? Pace.balanced,
      mustInclude: towns.length > (days ?? 3) ? towns.take(days ?? 3).toSet() : towns,
    );
  }
}
