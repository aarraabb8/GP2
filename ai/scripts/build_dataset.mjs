// Builds every generated file of the knowledge base from ai/datasets/src.
// Run from the repository root: node ai/scripts/build_dataset.mjs
import fs from 'node:fs';
import sources, { wikivoyage } from '../datasets/src/sources.mjs';
import planner from '../datasets/src/planner_places.mjs';
import extra from '../datasets/src/new_places.mjs';
import extraQueries from '../datasets/src/extra_queries.mjs';
import guides from '../datasets/src/guides.mjs';

const read = (p) => JSON.parse(fs.readFileSync(p, 'utf8'));
const OUT = 'ai/datasets/';
const factsAr = read('ai/datasets/src/facts_ar.json'); // Arabic for every fee, hour, season, note and opinion
const NV = 'Not verified';
const CHECKED = '2026-12-27';
const towns = { amman: ['Amman', 'Amman'], madaba: ['Madaba', 'Madaba'], jerash: ['Jerash', 'Jerash'], ajloun: ['Ajloun', 'Ajloun'], deadSea: ['Balqa', 'Dead Sea (Sweimeh)'], karak: ['Karak', 'Karak'], dana: ['Tafileh', 'Dana'], wadiMusa: ['Ma’an', 'Wadi Musa (Petra)'], wadiRum: ['Aqaba', 'Wadi Rum'], aqaba: ['Aqaba', 'Aqaba'] };
const govAr = { Amman: 'عمّان', Madaba: 'مادبا', Jerash: 'جرش', Ajloun: 'عجلون', Balqa: 'البلقاء', Karak: 'الكرك', Tafileh: 'الطفيلة', 'Ma’an': 'معان', Aqaba: 'العقبة', Irbid: 'إربد', Mafraq: 'المفرق', Zarqa: 'الزرقاء' };
const missing = new Set();
const used = {};
const srcOf = (codes) => (codes ?? '').split(' ').filter(Boolean).flatMap((c) => {
  const s = c.startsWith('wv:') ? wikivoyage(c.slice(3)) : sources[c];
  if (!s) { missing.add(c); return []; }
  used[c] = s; return [c];
});
const words = (s) => (s ?? '').split(' ').filter(Boolean);

// 22 restaurants of the app, read from the Dart catalogue so there is one truth.
const dart = fs.readFileSync('lib/features/food/data/restaurant_catalog.dart', 'utf8').split('const List<Restaurant> _all')[1];
const consts = { _wb: 'The World’s 50 Best (Discovery)', _lp: 'Lonely Planet', _ct: 'Culture Trip' };
const restaurants = dart.split(/\n  Restaurant\(/).slice(1).map((b) => {
  const str = (k) => { const m = b.match(new RegExp('\\b' + k + ":\\s*'((?:\\\\.|[^'\\\\])*)'")); return m ? m[1].replace(/\\(.)/g, '$1') : null; };
  const list = (k) => { const m = b.match(new RegExp('\\b' + k + ':\\s*\\[([^\\]]*)\\]')); return m ? [...m[1].matchAll(/'((?:\\.|[^'\\])*)'/g)].map((x) => x[1].replace(/\\(.)/g, '$1')) : []; };
  return { id: str('id'), nameEn: str('nameEn'), nameAr: str('nameAr'), town: b.match(/town: JordanTown\.(\w+)/)[1], address: str('addressEn'), kind: b.match(/FoodKind\.(\w+)/)[1], cuisineEn: str('cuisineEn'), cuisineAr: str('cuisineAr'), en: str('aboutEn'), ar: str('aboutAr'), dishesEn: list('dishesEn'), dishesAr: list('dishesAr'), price: Number(b.match(/priceLevel: (\d)/)?.[1] ?? 0), hours: str('hoursReported'), veg: /vegetarianFriendly: true/.test(b),
    sources: [...b.matchAll(/SourceRef\((?:'((?:\\.|[^'\\])*)'|(\w+)),\s*'([^']+)'/g)].map((m) => ({ title: m[1] ?? consts[m[2]] ?? m[2], url: m[3] })) };
});
const arNames = { hashem: 'مطعم هاشم', sufra: 'مطعم سفرة', 'falafel-al-quds': 'فلافل القدس', 'tawaheen-al-hawa': 'طواحين الهوا', 'reem-shawarma': 'شاورما الريم', 'wild-jordan': 'كافيه وايلد جوردن', jafra: 'مطعم جفرا', tannoureen: 'مطعم تنورين', 'lebanese-house': 'البيت اللبناني (أم خليل)', 'ajloun-reserve-rooftop': 'مطعم محمية غابات عجلون', 'kir-heres': 'مطعم كير هيريس', 'dana-al-salam': 'مطعم السلام، ضانا', 'petra-kitchen': 'بترا كيتشن', 'red-cave': 'مطعم الكهف الأحمر', 'al-qantarah': 'مطعم القنطرة', 'sajiat-al-janoob': 'صاجيات الجنوب', captains: 'مطعم الكابتن', 'al-shami-aqaba': 'مطعم الشامي' };

const raw = [];
for (const p of read('tool/planner/places.json')) {
  const d = planner[p.id]; if (!d) throw new Error('No text for ' + p.id);
  raw.push({ id: p.id, planner: true, category: p.interests.includes('beaches') ? 'beach' : p.interests[0] === 'history' ? 'historical' : p.interests[0] === 'food' ? 'food' : ['nature', 'hiking', 'desert'].includes(p.interests[0]) ? 'nature' : 'experience', gov: p.id === 'as-salt' || /salt|baptism/.test(p.id) ? 'Balqa' : towns[p.town][0], town: p.town, lat: p.latitude, lng: p.longitude, en: p.name_en, ar: p.name_ar, tags: [...p.interests.filter((i) => i !== 'hiddenGems' || p.less_visited), ...words(d.tags)], min: d.m ?? p.visit_minutes, d, p });
}
for (const [id, category, gov, town, lat, lng, en, ar, tags, min, d] of extra) raw.push({ id, category, gov, town, lat, lng, en, ar, tags: [...words(tags), ...words(d.tags)], min, d });

const photosExtra = fs.existsSync('ai/images/extra_photos.json') ? read('ai/images/extra_photos.json') : {};
const km = (a, b) => { const r = Math.PI / 180, h = Math.sin((b.lat - a.lat) * r / 2) ** 2 + Math.cos(a.lat * r) * Math.cos(b.lat * r) * Math.sin((b.lng - a.lng) * r / 2) ** 2; return 12742 * Math.asin(Math.sqrt(h)); };
const isFood = (r) => r.category === 'food';
const near = (r) => r.lat == null ? [] : raw.filter((o) => o !== r && o.lat != null && !isFood(o) && km(r, o) < 25).sort((a, b) => km(r, a) - km(r, b)).slice(0, 5).map((o) => ({ id: o.id, km: Math.round(km(r, o) * 10) / 10 }));

const places = raw.map((r) => {
  const { d, p } = r; const src = srcOf(d.src); if (p) { used.planner = sources.planner; src.push('planner'); }
  const official = src.some((c) => used[c].type === 'official');
  const suits = words(d.f);
  const closed = p?.closed_months ?? [];
  return {
    id: r.id, name_en: r.en, name_ar: r.ar, alternative_names: d.alt ? [].concat(d.alt) : [],
    category: r.category, subcategory: [...new Set(r.tags)][0] ?? NV, tags: [...new Set(r.tags)],
    governorate: r.gov, governorate_ar: govAr[r.gov], town: r.town ? towns[r.town][1] : r.gov, planner_town: r.town, address: NV,
    latitude: r.lat, longitude: r.lng, position_status: r.lat == null ? NV : 'From the listed source; approximate',
    short_description_en: d.en.split(/(?<=[.!])\s/)[0], short_description_ar: d.ar.split(/(?<=[.!؟])\s/)[0], description_en: d.en, description_ar: d.ar,
    significance: r.tags.includes('history') || r.category === 'religious' ? d.en : 'Not applicable',
    why_visit: d.w ?? d.en,
    community: d.w || d.c ? { recommended_for: d.w ?? NV, common_complaints: d.c ?? NV, note: 'Opinion gathered from travellers, guides and forums. Not a JordanSide rating.' } : { recommended_for: NV, common_complaints: NV },
    activities: d.a ? [].concat(d.a) : [...new Set(r.tags)].filter((t) => !['hiddenGems', 'romantic', 'family'].includes(t)),
    recommended_visitor_type: suits.length ? suits : [NV], duration_minutes: r.min ?? null,
    best_season: d.s ?? (closed.length ? 'Seasonal: closed in months ' + closed.join(', ') : 'All year; March to May and September to November are most comfortable'), best_time_of_day: d.t ?? NV,
    budget_level: d.b ?? NV, entrance_fee: d.fee ?? NV, opening_hours: d.h ?? 'Not verified; requires confirmation',
    accessibility: d.x ?? (p ? { easy: 'Easy walking; step-free access not verified', moderate: 'Moderate walking', hard: 'Hard walking' }[p.walk] ?? NV : NV),
    family_suitability: p?.min_age ? 'Minimum age ' + p.min_age : suits.includes('family') ? 'Suitable' : NV,
    solo_suitability: suits.includes('solo') ? 'Suitable' : NV, photography_suitability: r.tags.includes('photography') || suits.includes('photographers') ? 'Recommended' : NV,
    nearby_attractions: near(r), nearby_restaurants: restaurants.filter((x) => x.town === r.town).map((x) => x.id).slice(0, 5),
    transportation: d.tr ?? NV, parking: NV, safety_notes: d.z ?? null, guide_needed: p?.guide_needed ?? /guide/i.test(d.z ?? ''), closed_months: closed, min_age: p?.min_age ?? null,
    sources: src, last_verified: p?.checked_on ?? CHECKED,
    confidence: d.conf ?? (src.length >= 3 && official ? 'high' : 'medium'),
    in_planner: !!r.planner, photo: p?.photo_url ? { url: p.photo_url, author: p.photo_author, license: p.photo_license, page: p.photo_page_url, of_area: !!p.photo_of_area } : photosExtra[r.id] ?? null,
    queries: d.q ?? [],
  };
});
for (const r of restaurants) {
  const codes = r.sources.map((s, i) => { const c = `rest:${r.id}:${i}`; used[c] = { ...s, type: 'guide', license: 'Copyright of the publisher; facts restated in our own words', search_summary_only: true }; return c; });
  places.push({
    id: 'food-' + r.id, app_restaurant_id: r.id, name_en: r.nameEn, name_ar: r.nameAr ?? arNames[r.id] ?? r.nameEn, alternative_names: [], category: 'food', subcategory: r.kind, tags: ['food', ...(r.veg ? ['vegetarian'] : [])],
    governorate: towns[r.town][0], governorate_ar: govAr[towns[r.town][0]], town: towns[r.town][1], planner_town: r.town, address: r.address, latitude: null, longitude: null, position_status: 'Town only; exact pin not verified',
    short_description_en: r.en.split(/(?<=[.!])\s/)[0], short_description_ar: r.ar.split(/(?<=[.!؟])\s/)[0], description_en: `${r.en} Known for: ${r.dishesEn.join(', ')}.`, description_ar: `${r.ar} معروف بـ: ${r.dishesAr.join('، ')}.`, significance: 'Not applicable', why_visit: r.en,
    community: { recommended_for: NV, common_complaints: NV }, activities: ['eat'], recommended_visitor_type: [NV], duration_minutes: 60, best_season: 'All year', best_time_of_day: NV, budget_level: ['Not verified', 'low', 'mid', 'high'][r.price], entrance_fee: 'None', opening_hours: r.hours ? r.hours + ' (as reported)' : NV,
    accessibility: NV, family_suitability: NV, solo_suitability: NV, photography_suitability: NV, nearby_attractions: [], nearby_restaurants: [], transportation: NV, parking: NV, safety_notes: null, guide_needed: false, closed_months: [], min_age: null, sources: codes, last_verified: '2026-12-01', confidence: r.sources.length > 1 ? 'medium' : 'low', in_planner: false, photo: null,
    queries: [`${r.cuisineEn} ${towns[r.town][1]}`, `${r.cuisineAr}`, ...r.dishesEn.slice(0, 2).map((x) => `${x} in ${towns[r.town][1]}`), ...r.dishesAr.slice(0, 2)],
  });
}
const topics = guides.map(([id, kind, en, ar, d]) => ({ id, kind, name_en: en, name_ar: ar, description_en: d.en, description_ar: d.ar, planner_town: d.town ?? null, sources: srcOf(d.src), last_verified: CHECKED, status: /not verified/i.test(d.en) ? 'Partly verified' : 'Reported by the listed sources; confirm before travel', queries: d.q }));

// ---- outputs
const w = (f, x) => fs.writeFileSync(OUT + f, typeof x === 'string' ? x : JSON.stringify(x, null, 1) + '\n');
w('places.json', places); w('guides.json', topics); w('sources.json', used);
const flat = (v) => v == null ? '' : typeof v === 'object' ? (Array.isArray(v) && typeof v[0] !== 'object' ? v.join('; ') : JSON.stringify(v)) : String(v);
const cols = Object.keys(places[0]);
w('places.csv', '\ufeff' + [cols.join(','), ...places.map((p) => cols.map((c) => '"' + flat(p[c]).replace(/"/g, '""') + '"').join(','))].join('\r\n') + '\r\n');
w('community_recommendations.json', places.filter((p) => p.community.recommended_for !== NV || p.community.common_complaints !== NV).map((p) => ({ place_id: p.id, ...p.community, sources: p.sources, original: false, transformation: 'Summarised in our own words; no review text copied' })));
fs.mkdirSync('ai/images', { recursive: true });
fs.writeFileSync('ai/images/images.json', JSON.stringify(places.filter((p) => p.photo).map((p) => ({ place_id: p.id, source_url: p.photo.page, file_url: p.photo.url, creator: p.photo.author, license: p.photo.license, attribution: `${p.photo.author}, ${p.photo.license}, via Wikimedia Commons`, accessed: p.last_verified, alt_text_en: p.name_en, alt_text_ar: p.name_ar, shows_area_only: p.photo.of_area ?? false })), null, 1) + '\n');
const osrm = read('ai/sources/osrm_table.json');
w('transport.json', { driving_table: osrm, driving_note: 'Computed by OSRM on OpenStreetMap roads without traffic. Estimates, not promises.', guides: topics.filter((t) => t.kind === 'transport') });

// Database-ready records. A proposal: nothing here has been applied to a database.
const sql = (v) => v == null ? 'null' : "'" + String(v).replace(/'/g, "''") + "'";
w('knowledge_records.sql', `-- PROPOSAL, NOT APPLIED. Made by ai/scripts/build_dataset.mjs. Needs the team's agreement first.
create table public.travel_knowledge (
  id text primary key, kind text not null, name_en text not null, name_ar text not null,
  governorate text, latitude double precision, longitude double precision,
  confidence text not null, last_verified date not null, record jsonb not null
);
alter table public.travel_knowledge enable row level security;
create policy "everyone reads travel knowledge" on public.travel_knowledge for select using (true);
insert into public.travel_knowledge values
${places.map(({ queries, ...p }) => `(${[p.id, p.category, p.name_en, p.name_ar, p.governorate].map(sql).join(', ')}, ${p.latitude ?? 'null'}, ${p.longitude ?? 'null'}, ${sql(p.confidence)}, ${sql(p.last_verified)}, ${sql(JSON.stringify({ ...p, sources: p.sources.map((c) => ({ title: used[c].title, url: used[c].url })) }))})`).join(',\n')};
`);

// Compact file used by the app and the server. One shape for places and guides.
const compact = [...places.map((p) => ({ id: p.id, k: p.category, en: p.name_en, ar: p.name_ar, g: p.governorate, ga: p.governorate_ar, t: p.planner_town, la: p.latitude, lo: p.longitude, de: p.description_en, da: p.description_ar, tags: p.tags, f: p.recommended_visitor_type.filter((x) => x !== NV), m: p.duration_minutes,
  fee: p.entrance_fee === NV ? null : p.entrance_fee, h: /Not verified/.test(p.opening_hours) ? null : p.opening_hours, s: p.best_season, tm: p.best_time_of_day === NV ? null : p.best_time_of_day, b: p.budget_level === NV ? null : p.budget_level, x: p.accessibility === NV ? null : p.accessibility, tr: p.transportation === NV ? null : p.transportation, z: p.safety_notes, op: p.community.recommended_for === NV ? null : p.community.recommended_for, no: p.community.common_complaints === NV ? null : p.community.common_complaints,
  gd: p.guide_needed || undefined, cm: p.closed_months.length ? p.closed_months : undefined, age: p.min_age ?? undefined, pl: p.in_planner || undefined, r: p.app_restaurant_id, c: p.confidence, v: p.last_verified, src: p.sources.map((c) => [used[c].title, used[c].url]), ph: p.photo ? [p.photo.url, p.photo.author, p.photo.license, p.photo.page] : null })),
  ...topics.map((t) => ({ id: t.id, k: t.kind, en: t.name_en, ar: t.name_ar, t: t.planner_town, de: t.description_en, da: t.description_ar, tags: [], f: [], c: 'medium', v: t.last_verified, src: t.sources.map((c) => [used[c].title, used[c].url]), ph: null }))]
  .map((r) => ({ ...r, A: r.k === 'transport' || r.k === 'practical' ? null : Object.fromEntries(['fee', 'h', 's', 'tm', 'b', 'x', 'tr', 'z', 'op', 'no'].filter((k) => r[k]).map((k) => { if (!factsAr[r[k]]) throw new Error(`No Arabic for "${r[k]}" (${r.id})`); return [k, factsAr[r[k]]]; })) }))
  .map((r) => Object.fromEntries(Object.entries(r).filter(([, v]) => v != null)));
fs.mkdirSync('assets/ai', { recursive: true });
fs.writeFileSync('assets/ai/knowledge.json', JSON.stringify(compact));
fs.writeFileSync('supabase/functions/travel-chat/knowledge.json', JSON.stringify(compact.map(({ A, src, ph, la, lo, tags, f, ...r }) => r))); // same facts for the server
const pairs = [...places, ...topics].flatMap((p) => [...p.queries, ...(extraQueries[p.id] ?? [])].map((q) => ({ query: q, id: p.id, lang: /[\u0600-\u06ff]/.test(q) ? 'ar' : 'en' })));
for (const id in extraQueries) if (![...places, ...topics].some((p) => p.id === id)) throw new Error('extra questions for unknown ' + id);
fs.mkdirSync('ai/training', { recursive: true });
fs.writeFileSync('ai/training/seed_queries.jsonl', pairs.map((p) => JSON.stringify(p)).join('\n') + '\n');
console.log({ places: places.length, guides: topics.length, sources: Object.keys(used).length, queries: pairs.length, photos: places.filter((p) => p.photo).length, compactKB: Math.round(fs.statSync('assets/ai/knowledge.json').size / 1024) });
if (missing.size) console.log('source codes without a URL (dropped):', [...missing].join(' '));
