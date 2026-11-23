import 'package:flutter/foundation.dart';

/// One narrated chapter of a story.
@immutable
class StoryChapter {
  const StoryChapter({required this.titleEn, required this.titleAr, required this.textEn, required this.textAr});
  final String titleEn, titleAr, textEn, textAr;
}

/// Cultural story for a Hidden Gem.
///
/// Every story is [verified] = false until the JordanSide heritage team has
/// checked each claim against a source; the UI then labels it "Sample —
/// awaiting verification". Only widely documented facts are stated, and
/// nothing here should be read as a verified history.
@immutable
class GemStory {
  const GemStory({
    required this.placeId,
    required this.aboutEn,
    required this.aboutAr,
    required this.historyEn,
    required this.historyAr,
    required this.significanceEn,
    required this.significanceAr,
    required this.chapters,
    this.verified = false,
    this.latitude,
    this.longitude,
  });

  final String placeId;
  final String aboutEn, aboutAr, historyEn, historyAr, significanceEn, significanceAr;

  /// Audio narration, read aloud by the device's text-to-speech voice. The
  /// same text is the transcript.
  final List<StoryChapter> chapters;
  final bool verified;

  /// Approximate location for "Open in Maps" (null = search by name).
  final double? latitude, longitude;
}

const gemStories = <String, GemStory>{
  'amra': GemStory(
    placeId: 'amra',
    latitude: 31.8019,
    longitude: 36.5864,
    aboutEn: 'A small desert building east of Amman, famous for the paintings that cover its inner walls and domes.',
    aboutAr: 'مبنى صحراوي صغير شرق عمّان، يشتهر بالرسوم التي تغطي جدرانه وقبابه من الداخل.',
    historyEn: 'Qusayr Amra is usually dated to the Umayyad period (early 8th century) and is listed by UNESCO as a World Heritage Site. '
        'Details such as who built it and exactly when are still discussed by historians.',
    historyAr: 'يُؤرَّخ قصير عمرة عادةً بالعصر الأموي (أوائل القرن الثامن الميلادي)، وهو مُدرج على قائمة التراث العالمي لليونسكو. '
        'ولا تزال تفاصيل مثل هوية بانيه وتاريخه الدقيق موضع نقاش بين المؤرخين.',
    significanceEn: 'Its wall paintings — hunting scenes, musicians, daily life and a painted sky — are among the best-known early Islamic-era artworks.',
    significanceAr: 'تُعد رسومه الجدارية — مشاهد الصيد والموسيقيين والحياة اليومية وسماء مرسومة — من أشهر أعمال الفن في بدايات العصر الإسلامي.',
    chapters: [
      StoryChapter(
        titleEn: 'Arriving in the desert',
        titleAr: 'الوصول إلى الصحراء',
        textEn: 'Out on the flat basalt plain east of Amman, a low building of stone and three small domes stands almost alone. '
            'From outside it looks simple. Step inside, and the walls begin to talk.',
        textAr: 'في السهل البازلتي المنبسط شرق عمّان، يقف مبنى منخفض من الحجر بثلاث قباب صغيرة شبه وحيد. '
            'يبدو بسيطًا من الخارج، لكن ما إن تدخل حتى تبدأ الجدران بالكلام.',
      ),
      StoryChapter(
        titleEn: 'The painted walls',
        titleAr: 'الجدران المرسومة',
        textEn: 'Hunters, musicians, craftsmen and animals fill the walls. In one small dome, a painted sky shows the constellations. '
            'Look slowly: the colours are faint, and the light from the doorway changes what you see.',
        textAr: 'يملأ الصيادون والموسيقيون والحرفيون والحيوانات الجدران. وفي إحدى القباب الصغيرة سماء مرسومة تُظهر الأبراج. '
            'تمهّل في النظر: الألوان باهتة، وضوء المدخل يغيّر ما تراه.',
      ),
      StoryChapter(
        titleEn: 'Visiting with care',
        titleAr: 'زيارة بعناية',
        textEn: 'The paintings are fragile. Do not touch the walls or use a flash. '
            'This narration is sample content and will be reviewed by the JordanSide heritage team.',
        textAr: 'الرسوم هشّة، فلا تلمس الجدران ولا تستخدم الفلاش. '
            'هذا السرد محتوى تجريبي وسيراجعه فريق التراث في JordanSide.',
      ),
    ],
  ),
  'touqan': GemStory(
    placeId: 'touqan',
    latitude: 32.0392,
    longitude: 35.7272,
    aboutEn: 'A courtyard house in the old centre of As-Salt, a hill town of honey-coloured limestone above the Jordan Valley.',
    aboutAr: 'بيت ذو حوش في وسط السلط القديم، مدينة على التلال من الحجر الجيري بلون العسل تطل على وادي الأردن.',
    historyEn: 'As-Salt was inscribed on the UNESCO World Heritage List in 2021. '
        '[Sample — to be verified] The history of this specific house, its builders and dates must be confirmed by a local historian before release.',
    historyAr: 'أُدرجت السلط على قائمة التراث العالمي لليونسكو عام 2021. '
        '[نص تجريبي — يُدقَّق لاحقًا] يجب أن يؤكد مؤرخ محلي تاريخ هذا البيت وبُناته وتواريخه قبل النشر.',
    significanceEn: 'Stairways, shared courtyards and neighbourhoods where families of different backgrounds lived side by side are part of what the town is known for.',
    significanceAr: 'الأدراج والأحواش المشتركة والأحياء التي عاشت فيها عائلات من خلفيات مختلفة جنبًا إلى جنب جزء مما تُعرف به المدينة.',
    chapters: [
      StoryChapter(
        titleEn: 'Climbing into the old town',
        titleAr: 'الصعود إلى البلدة القديمة',
        textEn: 'In As-Salt the streets are stairs. Yellow stone houses climb the hillsides, one roof below the next doorway.',
        textAr: 'في السلط الشوارع أدراج. تتسلق البيوت الحجرية الصفراء سفوح التلال، سطح كل بيت تحت عتبة الذي يليه.',
      ),
      StoryChapter(
        titleEn: 'The courtyard',
        titleAr: 'الحوش',
        textEn: '[Sample] Inside the gate, a courtyard opens to the sky. Afternoon light falls through the carved window screens. '
            'This part of the story will be written with a local historian.',
        textAr: '[نص تجريبي] خلف البوابة ينفتح حوش على السماء، ويتسلل ضوء العصر عبر المشربيات المنحوتة. '
            'سيُكتب هذا الجزء من الحكاية مع مؤرّخ محلي.',
      ),
    ],
  ),
  'rainbow': GemStory(
    placeId: 'rainbow',
    latitude: 31.9505,
    longitude: 35.9187,
    aboutEn: 'The stepped lanes around Rainbow Street on Jabal Amman, best seen early in the morning before the cafés open.',
    aboutAr: 'الأزقة المدرّجة حول شارع الرينبو في جبل عمّان، وأجمل ما تكون صباحًا قبل أن تفتح المقاهي.',
    historyEn: '[Sample — to be verified] Jabal Amman is one of the older residential hills of the modern city. '
        'Dates and names will be added once checked against sources.',
    historyAr: '[نص تجريبي — يُدقَّق لاحقًا] جبل عمّان من أقدم التلال السكنية في المدينة الحديثة. '
        'ستُضاف التواريخ والأسماء بعد التحقق منها من المصادر.',
    significanceEn: 'White and cream limestone facades give Amman its look; these stairs show it at a walking pace.',
    significanceAr: 'تمنح الواجهات الحجرية البيضاء والكريمية عمّان طابعها، وهذه الأدراج تُريك إياها على مهل.',
    chapters: [
      StoryChapter(
        titleEn: 'Before the city wakes',
        titleAr: 'قبل أن تستيقظ المدينة',
        textEn: 'At seven in the morning the stairs are quiet. The limestone is cool and pale, and the city below is still waking.',
        textAr: 'في السابعة صباحًا تكون الأدراج هادئة. الحجر بارد وشاحب، والمدينة في الأسفل ما زالت تستيقظ.',
      ),
    ],
  ),
};
