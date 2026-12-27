// The places the trip planner may choose, with where each fact comes from.
// Run from the repository root: node tool/planner/build_places.js
// It writes the dataset, the Dart catalogue and the SQL that fills the
// planner_places table. Then, for the server's copy:
//   UPDATE_AI_CATALOG=1 flutter test test/ai_planner_test.dart
//
// Rules for a place to be listed:
//  - named by an official source (Jordan Tourism Board, Jordan Pass, RSCN), or
//    by a published guide where the official page names none (marked "guide");
//  - not in an area the UK or US travel advice says to avoid, and not beside
//    the borders with Syria or Iraq;
//  - water valleys are closed to the planner from November to March, the months
//    the UK advice gives for flash floods;
//  - no closed places, and no activity that needs a licence (diving).
// Photos are in tool/planner/photos.json, by place id. Only openly licensed
// photos, each with its author, licence and page: the credit must be shown
// wherever the photo is. "area" means no open photo of the place itself was
// found, so the photo shows what is around it.
// "stay" is our estimate in minutes unless the source gives a duration.
const fs = require('fs');
const PHOTOS = JSON.parse(fs.readFileSync('tool/planner/photos.json', 'utf8'));
const CHECKED = '2026-12-26';
const T = (p) => `https://international.visitjordan.com/Wheretogo/${p}`;
const JP = 'https://jordanpass.jo/Contents/Jordan_Attractions.aspx';
const R = (n) => `https://www.rscn.org.jo/reserve/${n}`;
const LP = 'https://www.lonelyplanet.com/articles/guide-to-wadi-rum';
const PW = 'https://planetware.com/jordan/exploring-wadi-rum-visitors-guide-jo-1-6.htm';
const TOWN = { amman: [31.9539, 35.9106], madaba: [31.7167, 35.7939], jerash: [32.2803, 35.8993], ajloun: [32.3326, 35.7517], deadSea: [31.719, 35.593], karak: [31.1853, 35.7048], dana: [30.6747, 35.613], wadiMusa: [30.3216, 35.4794], wadiRum: [29.576, 35.42], aqaba: [29.532, 35.0063] };
// The sites most visitors come for, planned before the rest. Our choice.
const TOP = new Set('amman-citadel roman-theatre oval-plaza ajloun-castle petra-siq treasury royal-tombs monastery rum-camp um-fruth deadsea-shore aqaba-reef dana-village karak-castle mount-nebo madaba-map baptism-site'.split(' '));
const RAIN = [1, 2, 3, 11, 12];
// id, English, Arabic, town, interests, stay, lat, lng, source, options
// `total: true`: the minutes already count the whole visit (the first 19 places).
const P = [
  ['amman-citadel', 'Amman Citadel', 'جبل القلعة', 'amman', 'history photography', 90, 31.9549, 35.9349, T('Amman'), { total: true }],
  ['roman-theatre', 'Roman Theatre', 'المدرج الروماني', 'amman', 'history', 60, 31.9516, 35.9393, T('Amman'), { total: true }],
  ['rainbow-street', 'Rainbow Street', 'شارع الرينبو', 'amman', 'culture food hiddenGems', 90, 31.9512, 35.9281, T('Amman'), { total: true, less: true }],
  ['ajloun-castle', 'Ajloun Castle', 'قلعة عجلون', 'ajloun', 'history photography', 90, 32.3252, 35.7273, T('Ajloun'), { total: true }],
  ['ajloun-forest', 'Ajloun Forest Reserve', 'محمية غابات عجلون', 'ajloun', 'nature hiking', 180, 32.3803, 35.7562, R(2), { total: true, less: true, walk: 'moderate' }],
  ['oval-plaza', 'Jerash · Oval Plaza', 'جرش · الساحة البيضاوية', 'jerash', 'history photography', 120, 32.2775, 35.8907, T('Jerash'), { total: true }],
  ['hadrians-arch', 'Hadrian’s Arch', 'قوس هادريان', 'jerash', 'history', 30, null, null, T('Jerash'), { total: true }],
  ['treasury', 'Petra · The Treasury', 'البترا · الخزنة', 'wadiMusa', 'history photography', 180, 30.3221, 35.4515, T('Petra'), { total: true, walk: 'moderate' }],
  ['monastery', 'Petra · The Monastery', 'البترا · الدير', 'wadiMusa', 'history hiking', 240, 30.3382, 35.431, T('Petra'), { total: true, walk: 'moderate' }],
  ['petra-siq', 'Petra · The Siq', 'البترا · السيق', 'wadiMusa', 'history hiddenGems', 60, null, null, T('Petra'), { total: true }],
  ['royal-tombs', 'Petra · Royal Tombs', 'البترا · الأضرحة الملكية', 'wadiMusa', 'history', 90, 30.3276, 35.4493, T('Petra'), { total: true, walk: 'moderate' }],
  ['high-place', 'Petra · High Place of Sacrifice', 'البترا · المذبح', 'wadiMusa', 'hiking nature', 150, 30.3215, 35.447, T('Petra'), { total: true, less: true, walk: 'hard' }],
  ['rum-camp', 'Wadi Rum desert evening', 'أمسية في صحراء وادي رم', 'wadiRum', 'desert relaxation', 180, null, null, T('wadi-rum'), { total: true }],
  ['um-fruth', 'Um Fruth Arch', 'قوس أم فروث', 'wadiRum', 'desert hiking photography', 90, 29.4687, 35.4492, LP, { total: true, walk: 'moderate' }],
  ['aqaba-reef', 'Aqaba coral reef', 'الشعاب المرجانية في العقبة', 'aqaba', 'beaches nature', 180, 29.4232, 34.9753, T('Aqaba'), { total: true }],
  ['aqaba-gulf', 'Aqaba Gulf shore', 'شاطئ خليج العقبة', 'aqaba', 'beaches relaxation', 120, null, null, T('Aqaba'), { total: true }],
  ['deadsea-shore', 'Dead Sea shore', 'شاطئ البحر الميت', 'deadSea', 'relaxation nature', 180, 31.716, 35.585, T('the-dead-sea'), { total: true }],
  ['mujib-siq', 'Wadi Mujib Siq', 'سيق وادي الموجب', 'deadSea', 'hiking nature', 180, 31.4671, 35.5731, R(9), { total: true, less: true, walk: 'hard', closed: RAIN, minAge: 18 }],
  ['dana-village', 'Dana Village', 'قرية ضانا', 'dana', 'nature hiking culture hiddenGems', 150, 30.6743, 35.6083, R(1), { total: true, less: true, walk: 'moderate' }],

  ['jordan-museum', 'The Jordan Museum', 'متحف الأردن', 'amman', 'history culture', 120, 31.9456, 35.9273, T('Amman')],
  ['folklore-museum', 'Jordan Folklore Museum', 'متحف الفلكلور الأردني', 'amman', 'history culture', 45, 31.9517, 35.939, T('Amman')],
  ['king-abdullah-mosque', 'King Abdullah I Mosque', 'مسجد الملك عبدالله الأول', 'amman', 'culture photography', 45, 31.9611, 35.9128, T('Amman')],
  ['downtown-amman', 'Downtown Amman markets', 'أسواق وسط البلد', 'amman', 'food culture', 90, 31.9497, 35.9347, T('Amman')],
  ['darat-al-funun', 'Darat al Funun', 'دارة الفنون', 'amman', 'culture hiddenGems relaxation', 60, 31.9542, 35.9305, T('Amman'), { less: true }],
  ['national-gallery', 'Jordan National Gallery of Fine Arts', 'المتحف الوطني الأردني للفنون الجميلة', 'amman', 'culture', 60, 31.9589, 35.9156, T('Amman'), { less: true }],
  ['automobile-museum', 'Royal Automobile Museum', 'متحف السيارات الملكي', 'amman', 'history culture', 90, 31.9831, 35.8263, T('Amman')],
  ['childrens-museum', 'Children’s Museum Jordan', 'متحف الأطفال الأردن', 'amman', 'culture', 120, 31.9844, 35.8257, T('Amman')],
  ['hejaz-railway', 'Hejaz Railway Museum', 'متحف سكة حديد الحجاز', 'amman', 'history hiddenGems', 60, 31.9685, 35.9682, T('Amman'), { less: true }],
  ['iraq-al-amir', 'Iraq al-Amir and Qasr al-Abd', 'عراق الأمير وقصر العبد', 'amman', 'history hiddenGems', 90, 31.9128, 35.7519, T('Amman'), { less: true }],
  ['salt-old-town', 'As-Salt Old Town', 'السلط القديمة', 'amman', 'history culture food hiddenGems', 150, 32.0387, 35.7262, JP, { less: true }],
  ['qusayr-amra', 'Qusayr Amra', 'قصير عمرة', 'amman', 'history desert photography hiddenGems', 60, 31.8018, 36.5875, JP, { less: true }],
  ['qasr-kharana', 'Qasr Kharana', 'قصر الخرانة', 'amman', 'history desert photography', 45, 31.729, 36.4628, JP, { less: true }],

  ['madaba-map', 'Madaba Mosaic Map · St George Church', 'خريطة مادبا الفسيفسائية · كنيسة القديس جورج', 'madaba', 'history culture photography', 45, 31.7177, 35.7941, T('Madaba')],
  ['madaba-park', 'Madaba Archaeological Park', 'متنزه مادبا الأثري', 'madaba', 'history culture', 60, 31.7162, 35.7955, T('Madaba')],
  ['madaba-museum', 'Madaba Archaeological Museum', 'متحف آثار مادبا', 'madaba', 'history', 45, 31.714, 35.7924, JP, { less: true }],
  ['mount-nebo', 'Mount Nebo', 'جبل نيبو', 'madaba', 'history photography relaxation', 75, 31.7682, 35.7253, T('Madaba')],
  ['mukawir', 'Mukawir (Machaerus)', 'مكاور', 'madaba', 'history hiking photography hiddenGems', 90, 31.5674, 35.6241, T('Madaba'), { less: true, walk: 'moderate' }],
  ['umm-ar-rasas', 'Umm ar-Rasas', 'أم الرصاص', 'madaba', 'history hiddenGems', 75, 31.5054, 35.921, T('Madaba'), { less: true }],
  ['main-hot-springs', 'Ma’in Hot Springs', 'حمامات ماعين', 'madaba', 'relaxation nature', 180, 31.6088, 35.6121, T('Madaba'), { closed: RAIN }],

  ['artemis-temple', 'Jerash · Temple of Artemis', 'جرش · معبد أرتميس', 'jerash', 'history photography', 45, 32.2819, 35.891, T('Jerash')],
  ['jerash-south-theatre', 'Jerash · South Theatre', 'جرش · المسرح الجنوبي', 'jerash', 'history culture', 30, 32.2767, 35.8892, T('Jerash')],
  ['jerash-museum', 'Jerash Archaeological Museum', 'متحف آثار جرش', 'jerash', 'history', 30, 32.278, 35.8916, T('Jerash')],
  ['dibbin-forest', 'Dibbin Forest Reserve', 'محمية غابات دبين', 'jerash', 'nature hiking relaxation hiddenGems', 120, 32.2415, 35.8142, R(7), { less: true }],

  ['mar-elias', 'Tell Mar Elias', 'تل مار إلياس', 'ajloun', 'history nature hiddenGems', 60, 32.3623, 35.7226, T('Ajloun'), { less: true }],
  ['rasoun-trail', 'Rasoun Trail', 'مسار راسون', 'ajloun', 'hiking nature hiddenGems', 180, 32.3803, 35.7562, R(2), { less: true, walk: 'moderate', guide: true }],
  ['orjan-trail', 'Orjan Village Trail', 'مسار قرية عرجان', 'ajloun', 'hiking nature food culture', 360, 32.3803, 35.7562, R(2), { less: true, walk: 'moderate', guide: true }],

  ['baptism-site', 'Baptism Site (Al-Maghtas)', 'موقع المعمودية (المغطس)', 'deadSea', 'history culture', 120, 31.8463, 35.5774, T('the-dead-sea'), { guide: true }],
  ['deadsea-panorama', 'Dead Sea Panorama', 'بانوراما البحر الميت', 'deadSea', 'photography relaxation nature', 60, 31.6295, 35.5844, T('the-dead-sea')],

  ['karak-castle', 'Karak Castle', 'قلعة الكرك', 'karak', 'history photography', 120, 31.1805, 35.7017, T('Karak'), { walk: 'moderate' }],
  ['lowest-point-museum', 'Museum at the Lowest Place on Earth', 'متحف أخفض مكان على الأرض', 'karak', 'history culture hiddenGems', 60, 31.0504, 35.5022, T('the-dead-sea'), { less: true }],

  ['rummana-trail', 'Dana · Rummana Mountain Trail', 'ضانا · مسار جبل الرمانة', 'dana', 'hiking nature photography', 120, 30.6908, 35.568, R(1), { less: true, walk: 'moderate', guide: true }],
  ['white-dome-trail', 'Dana · White Dome Trail', 'ضانا · مسار القبة البيضاء', 'dana', 'hiking nature', 240, 30.6743, 35.6083, R(1), { less: true, walk: 'moderate', guide: true }],
  ['wadi-dana-trail', 'Dana · Wadi Dana Trail', 'ضانا · مسار وادي ضانا', 'dana', 'hiking nature', 420, 30.6743, 35.6083, R(1), { less: true, walk: 'hard', guide: true, closed: RAIN }],
  ['shobak-castle', 'Shobak Castle', 'قلعة الشوبك', 'dana', 'history photography hiddenGems', 90, 30.5315, 35.5609, JP, { less: true, walk: 'moderate' }],

  ['petra-museum', 'Petra Museum', 'متحف البترا', 'wadiMusa', 'history culture', 60, 30.3253, 35.4678, T('Petra')],
  ['little-petra', 'Little Petra', 'البترا الصغيرة', 'wadiMusa', 'history photography hiddenGems', 60, 30.3751, 35.4509, T('Petra'), { less: true }],

  ['lawrence-spring', 'Lawrence’s Spring', 'عين لورنس', 'wadiRum', 'desert history hiking', 60, 29.5598, 35.4102, T('wadi-rum'), { walk: 'moderate' }],
  ['khazali-canyon', 'Khazali Canyon', 'سيق خزعلي', 'wadiRum', 'desert history photography', 45, 29.518, 35.4235, PW, { closed: RAIN }],
  ['little-bridge', 'Little Rock Bridge', 'الجسر الصخري الصغير', 'wadiRum', 'desert photography', 45, 29.5204, 35.443, PW, { walk: 'moderate' }],
  ['burdah-bridge', 'Burdah Rock Bridge', 'جسر بردة الصخري', 'wadiRum', 'desert hiking photography', 240, 29.4735, 35.5001, LP, { less: true, walk: 'hard', guide: true }],

  ['aqaba-castle', 'Aqaba Castle', 'قلعة العقبة', 'aqaba', 'history', 45, 29.5214, 35.002, T('Aqaba')],
  ['aqaba-museum', 'Aqaba Archaeological Museum', 'متحف آثار العقبة', 'aqaba', 'history culture', 45, 29.5216, 35.0015, T('Aqaba')],
  ['ayla-ruins', 'Islamic Ayla ruins', 'آثار أيلة الإسلامية', 'aqaba', 'history hiddenGems', 30, 29.5306, 34.9999, T('Aqaba'), { less: true }],
  ['sharif-hussein-mosque', 'Sharif Hussein bin Ali Mosque', 'مسجد الشريف الحسين بن علي', 'aqaba', 'culture photography', 30, 29.5277, 35.0024, T('Aqaba')],
  ['aqaba-aquarium', 'Aqaba Aquarium', 'أكواريوم العقبة', 'aqaba', 'nature culture', 60, 29.4581, 34.9768, T('Aqaba')],
];
const rad = (d) => (d * Math.PI) / 180;
const km = ([a, b], [c, d]) => 6371 * 2 * Math.asin(Math.sqrt(Math.sin(rad(c - a) / 2) ** 2 + Math.cos(rad(a)) * Math.cos(rad(c)) * Math.sin(rad(d - b) / 2) ** 2));
const rows = P.map(([id, name_en, name_ar, town, interests, stay, latitude, longitude, source_url, o = {}]) => {
  const far = latitude === null ? 0 : km(TOWN[town], [latitude, longitude]);
  // More than 5 km out of town: the drive there and back is part of the time.
  // Road length is taken as 1.3 times the straight line.
  const road = o.total || far <= 5 ? 0 : 2 * ((far * 1.3) / (far > 30 ? 70 : 45)) * 60;
  return {
    id, name_en, name_ar, town, interests: interests.split(' '),
    visit_minutes: stay + Math.ceil(road / 15) * 15, road_minutes: Math.ceil(road / 15) * 15,
    highlight: TOP.has(id), less_visited: !!o.less, walk: o.walk ?? 'easy', guide_needed: !!o.guide, closed_months: o.closed ?? [], min_age: o.minAge ?? null,
    latitude, longitude, source_url, checked_on: CHECKED,
    photo_url: PHOTOS[id]?.url ?? null, photo_author: PHOTOS[id]?.author ?? null, photo_license: PHOTOS[id]?.license ?? null, photo_page_url: PHOTOS[id]?.page ?? null, photo_of_area: !!PHOTOS[id]?.area,
  };
});
if (new Set(rows.map((r) => r.id)).size !== rows.length) throw 'two places with one id';
for (const id in PHOTOS) if (!rows.some((r) => r.id === id)) throw `photo for an unknown place: ${id}`;
fs.writeFileSync('tool/planner/places.json', JSON.stringify(rows, null, 1) + '\n');

const q = (s) => `'${s.replace(/'/g, "\\'")}'`;
fs.writeFileSync('lib/features/planner/engine/planner_places.g.dart', `// GENERATED from tool/planner/build_places.js. Do not edit by hand.
part of 'planner_catalog.dart';

const List<PlannerPlace> _bundled = [
${rows.map((r) => `  PlannerPlace(id: ${q(r.id)}, nameEn: ${q(r.name_en)}, nameAr: ${q(r.name_ar)}, town: JordanTown.${r.town}, interests: {${r.interests.map((i) => `Interest.${i}`).join(', ')}}, visitMinutesEstimate: ${r.visit_minutes}${r.road_minutes ? `, roadMinutes: ${r.road_minutes}` : ''}${r.highlight ? ', highlight: true' : ''}${r.less_visited ? ', lessVisited: true' : ''}${r.walk !== 'easy' ? `, walk: Walk.${r.walk}` : ''}${r.guide_needed ? ', guideNeeded: true' : ''}${r.closed_months.length ? `, closedMonths: {${r.closed_months.join(', ')}}` : ''}${r.min_age ? `, minAge: ${r.min_age}` : ''}),`).join('\n')}
];
`);
const s = (v) => (v === null ? 'null' : typeof v === 'string' ? `'${v.replace(/'/g, "''")}'` : Array.isArray(v) ? `'{${v.join(',')}}'` : String(v));
rows.forEach((r, i) => (r.position = (i + 1) * 10));
const cols = Object.keys(rows[0]);
fs.writeFileSync('tool/planner/places.sql', `insert into public.planner_places (${cols.join(', ')}) values\n${rows.map((r) => `  (${cols.map((c) => s(r[c])).join(', ')})`).join(',\n')};\n`);
const n = {};
for (const r of rows) n[r.town] = (n[r.town] ?? 0) + 1;
console.log(rows.length, n);
for (const r of rows.filter((r) => r.latitude !== null)) { const d = km(TOWN[r.town], [r.latitude, r.longitude]); if (d > 12) console.log(r.id, d.toFixed(0) + ' km', r.visit_minutes); }

// The same list for people to review.
const TOWN_AR = { jerash: 'جرش', ajloun: 'عجلون', amman: 'عمّان', madaba: 'مادبا', deadSea: 'البحر الميت', karak: 'الكرك', dana: 'ضانا والشوبك', wadiMusa: 'البترا', wadiRum: 'وادي رم', aqaba: 'العقبة' };
const WALK_AR = { easy: 'سهل', moderate: 'متوسط', hard: 'صعب' };
const rules = (r) => [r.guide_needed && 'مع دليل', r.closed_months.length && 'مش بشهور السيول (11 إلى 3)', r.min_age && `العمر ${r.min_age}+`, r.walk === 'hard' && !r.min_age && 'مش للأطفال تحت 10'].filter(Boolean).join('، ');
fs.writeFileSync('docs/planner_places.md', `# أماكن الـ planner (${rows.length} مكان)

ملف مولّد من \`tool/planner/build_places.js\`. التعديل هناك، مش هون. آخر مراجعة للمصادر: ${CHECKED}.

## شو يعني "آمن" هون

المكان ما بيدخل القائمة إلا إذا:

- إله مصدر منشور: هيئة تنشيط السياحة، أو Jordan Pass، أو الجمعية الملكية لحماية الطبيعة. أربع أماكن بوادي رم مصدرها دليل سفر منشور.
- مش بمنطقة بتنصح بريطانيا أو أمريكا ما ينراح عليها، ومش جنب حدود سوريا أو العراق.
- مش وادي ماء بموسم السيول. هاي الأماكن مسكّرة بالـ planner من شهر 11 لشهر 3.

هذا مش ضمان. [نصائح السفر البريطانية](https://www.gov.uk/foreign-travel-advice/jordan) بتتغير، ولازم حدا يراجعها كل فترة. أمريكا رافعة تحذيرها لكل الأردن للمستوى الثالث من 23 تشرين الأول 2026.

## شو تقدير منا

مدة الزيارة، وصعوبة المشي، وتصنيف الاهتمامات، ومنع المشي الصعب للأطفال تحت 10. عمر 18+ لسيق الموجب من أخبار منشورة، مش من صفحة المحمية. رسوم الدخول مش مسجلة. الإحداثيات من [OpenStreetMap](https://www.openstreetmap.org/copyright).

## الصور

كل صورة برخصة مفتوحة (Creative Commons أو ملكية عامة) من Wikimedia Commons. لازم اسم المصوّر والرخصة يظهروا وين ما ظهرت الصورة، مع رابط لصفحتها. الأماكن المكتوب عندها "صورة للمنطقة" ما لقينا إلها صورة مفتوحة للمكان نفسه.

## شو انترك برا وليش

- قصر برقع، وأم الجمال: قريبات من مناطق الحدود اللي عليها تحذير.
- أم قيس، وطبقة فحل: قريبات من الحدود، ومش بالمدن العشرة اللي بيعرفها الـ planner.
- مسارات الحبال ووديان السباحة والغوص: بدها شركة مرخّصة.

## القائمة

${Object.keys(TOWN_AR).map((t) => `### ${TOWN_AR[t]}

| الصورة | المكان | الاسم بالإنجليزي | الوقت بالدقايق | المشي | شروط | المصدر |
|---|---|---|---|---|---|---|
${rows.filter((r) => r.town === t).map((r) => `| ${r.photo_url ? `<img src="${r.photo_url}" width="160"><br>${r.photo_of_area ? 'صورة للمنطقة، مش للمكان نفسه<br>' : ''}[${r.photo_author}](${r.photo_page_url}), ${r.photo_license}` : ''} | ${r.name_ar} | ${r.name_en} | ${r.visit_minutes}${r.road_minutes ? ` (منها ${r.road_minutes} طريق)` : ''} | ${WALK_AR[r.walk]} | ${rules(r)} | [رابط](${r.source_url}) |`).join('\n')}`).join('\n\n')}
`);
