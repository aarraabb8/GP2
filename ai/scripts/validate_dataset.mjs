// Fails (exit 1) on broken records; prints the numbers for the quality report.
import fs from 'node:fs';
const read = (p) => JSON.parse(fs.readFileSync(p, 'utf8'));
const places = read('ai/datasets/places.json'), guides = read('ai/datasets/guides.json'), sources = read('ai/datasets/sources.json');
const errors = [], warns = [];
const ids = new Set();
const REQUIRED = ['id', 'name_en', 'name_ar', 'category', 'governorate', 'short_description_en', 'short_description_ar', 'entrance_fee', 'opening_hours', 'accessibility', 'sources', 'last_verified', 'confidence'];
const AR = /[\u0600-\u06ff]/;
for (const p of places) {
  if (ids.has(p.id)) errors.push('duplicate id ' + p.id); ids.add(p.id);
  for (const k of REQUIRED) if (p[k] == null || p[k] === '' || p[k].length === 0) errors.push(`${p.id}: empty ${k}`);
  if (!AR.test(p.name_ar)) errors.push(p.id + ': no Arabic name'); if (AR.test(p.description_en)) errors.push(p.id + ': Arabic in English text'); if (!AR.test(p.description_ar)) errors.push(p.id + ': no Arabic text');
  if ((p.latitude == null) !== (p.longitude == null)) errors.push(p.id + ': half a position');
  if (p.latitude != null && !(p.latitude > 29.1 && p.latitude < 33.4 && p.longitude > 34.9 && p.longitude < 39.4)) errors.push(p.id + ': position outside Jordan');
  for (const s of p.sources) if (!sources[s]?.url?.startsWith('http')) errors.push(`${p.id}: unknown source ${s}`);
  for (const n of [...p.nearby_attractions.map((x) => x.id)]) if (!places.some((x) => x.id === n)) errors.push(`${p.id}: unknown neighbour ${n}`);
  if (!['high', 'medium', 'low'].includes(p.confidence)) errors.push(p.id + ': confidence');
  if (p.photo && (!p.photo.author || !p.photo.license || !p.photo.page)) errors.push(p.id + ': photo without licence data');
  if (/\d/.test(p.entrance_fee) && !/(report|date|undated|verified|price|2026)/i.test(p.entrance_fee)) warns.push(`${p.id}: fee without a date: ${p.entrance_fee}`);
  if (!p.queries.some((q) => AR.test(q)) || !p.queries.some((q) => !AR.test(q))) warns.push(p.id + ': queries in one language only');
}
// Numbers in fees and hours that are attributed to Wikivoyage must be in the saved article.
for (const p of places) {
  const wiki = p.sources.filter((s) => s.startsWith('wv:')); if (!wiki.length || p.sources.some((s) => !s.startsWith('wv:') && s !== 'planner')) continue;
  const text = wiki.map((s) => fs.readFileSync(`ai/sources/wikivoyage/${s.slice(3)}.wiki`, 'utf8')).join(' ');
  for (const k of ['entrance_fee', 'opening_hours']) { const v = p[k].replace(/\(.*?\)/g, ''); for (const n of v.match(/\d+(?:[.:]\d+)?/g) ?? []) { const alt = n.replace(/^0/, '').replace(/:00$/, ''); if (!text.includes(n) && !text.includes(alt) && !(/:00$/.test(n) && text.includes(String(Number(n.split(':')[0]) - 12)))) errors.push(`${p.id}: ${k} "${n}" is not in ${wiki}`); } }
}
for (const g of guides) { if (ids.has(g.id)) errors.push('duplicate ' + g.id); ids.add(g.id); if (!g.sources.length) errors.push(g.id + ': no source'); if (!AR.test(g.description_ar)) errors.push(g.id + ': no Arabic'); }
const count = (k) => places.reduce((a, p) => ((a[p[k]] = (a[p[k]] ?? 0) + 1), a), {});
const pct = (k) => Math.round(100 * places.filter((p) => { const v = p[k]; return v != null && !(typeof v === 'string' && /^not verified/i.test(v)) && !(Array.isArray(v) && (!v.length || v[0] === 'Not verified')); }).length / places.length);
const report = { records: places.length, guides: guides.length, by_governorate: count('governorate'), by_category: count('category'), confidence: count('confidence'), filled_percent: Object.fromEntries(['latitude', 'entrance_fee', 'opening_hours', 'best_time_of_day', 'budget_level', 'transportation', 'accessibility', 'parking', 'safety_notes', 'photo', 'address'].map((k) => [k, pct(k)])), one_source_only: places.filter((p) => p.sources.length === 1).length, community_notes: places.filter((p) => p.community.recommended_for !== 'Not verified' || p.community.common_complaints !== 'Not verified').length, errors: errors.length, warnings: warns.length };
fs.mkdirSync('ai/reports', { recursive: true }); fs.writeFileSync('ai/reports/dataset_quality.json', JSON.stringify({ ...report, error_list: errors, warning_list: warns }, null, 1));
console.log(JSON.stringify(report, null, 1)); errors.forEach((e) => console.log('ERROR', e)); warns.slice(0, 30).forEach((e) => console.log('warn ', e));
process.exit(errors.length ? 1 : 0);
