// Finds openly licensed photos on Wikimedia Commons for the new places.
// Writes candidates; ai/images/extra_photos.json holds only those a person or Claude looked at.
import fs from 'node:fs';
const UA = { 'User-Agent': 'jordan-tourism-research/1.0 (student project)' };
const Q = { 'umm-qais': "Gadara Umm Qais", pella: 'Pella Jordan ruins Tabaqat Fahl', 'yarmouk-reserve': 'Yarmouk nature reserve Jordan', 'irbid-saraya': "Irbid museum", 'jordanian-heritage-museum': "Yarmouk University museum", 'irbid-downtown': "Irbid", 'ajloun-cable-car': "Ajloun teleferic", 'jerash-hippodrome': "Hippodrome Gerasa", 'jerash-festival': 'Jerash festival', 'umm-el-jimal': 'Umm el-Jimal', 'azraq-castle': 'Qasr al-Azraq', 'azraq-wetland': "Azraq wetland", shaumari: "Shaumari", 'qasr-hallabat': "Hallabat", 'qasr-burqu': 'Qasr Burqu', 'abu-jaber-house': "Salt Jordan museum", fuheis: 'Fuheis', weibdeh: "Weibdeh", 'souk-jara': "Jara Amman", 'dukes-diwan': "Duke's Diwan Amman", 'seven-sleepers': "Seven Sleepers Amman", 'abu-darwish': 'Abu Darwish Mosque', 'john-baptist-shrine': "Madaba John Baptist church", 'wadi-hidan': "Wadi Hidan", 'kings-highway': "Wadi Mujib", 'madaba-mosaic-shops': "Madaba mosaic", 'wadi-bin-hammad': 'Wadi Bin Hammad', 'wadi-numeira': 'Wadi Numeira', 'wadi-hasa': 'Wadi al-Hasa', 'lots-cave': "Lot cave Jordan", mutah: "Mu'tah", 'feynan-ecolodge': "Feynan", 'wadi-ghuweir': 'Wadi Ghuweir', sela: "Sela Tafila", 'petra-by-night': 'Petra by night', 'khubtha-trail': "Treasury Petra above", 'petra-back-trail': "Ad Deir Petra", 'jabal-haroun': "Jabal Harun", 'petra-great-temple': 'Great Temple Petra', humayma: 'Humayma', 'rum-jeep': 'Wadi Rum jeep', 'rum-dunes': "Wadi Rum dune", 'rum-balloon': 'Wadi Rum balloon', 'rum-camel': 'Wadi Rum camel', 'umm-ad-dami': 'Jabal Umm ad Dami', 'cedar-pride': "Cedar Pride", 'aqaba-birds': "Aqaba bird", 'glass-boat': "Aqaba boat", 'tala-bay': 'Tala Bay Aqaba', 'aqaba-fish-market': "Aqaba market", 'umm-qais-resthouse': "Umm Qais", 'iraq-al-amir-coop': "Iraq al-Amir", 'petra-pottery': "Nabataean pottery", 'afra-springs': 'Afra hot springs Jordan' };
// Commons asks for slow, serial requests: one every 5 s, and the wait it asks for, and results are kept between runs.
const FILE = 'ai/images/candidates.json';
const out = fs.existsSync(FILE) ? JSON.parse(fs.readFileSync(FILE, 'utf8')) : {};
let busy = 0;
for (const [id, q] of Object.entries(Q)) {
  if (out[id]?.length) continue;
  const u = 'https://commons.wikimedia.org/w/api.php?' + new URLSearchParams({ action: 'query', format: 'json', formatversion: '2', generator: 'search', gsrsearch: q + ' filetype:bitmap', gsrnamespace: '6', gsrlimit: '4', prop: 'imageinfo', iiprop: 'url|extmetadata|size', iiurlwidth: '960' });
  let r = await fetch(u, { headers: UA });
  if (r.status === 429) { await new Promise((x) => setTimeout(x, 1000 * (Number(r.headers.get('retry-after')) + 5 || 60))); r = await fetch(u, { headers: UA }); }
  if (!r.ok) { console.log('stopped at', id, r.status, 'retry-after', r.headers.get('retry-after')); break; }
  const j = await r.json();
  if (j.error) { console.log(id, j.error.code); await new Promise((x) => setTimeout(x, 45000)); if (++busy > 12) break; continue; }
  out[id] = (j.query?.pages ?? []).sort((a, b) => a.index - b.index).map((p) => { const i = p.imageinfo[0], m = i.extmetadata; return { file: p.title, url: i.thumburl, page: i.descriptionurl, author: (m.Artist?.value ?? '').replace(/<[^>]+>/g, '').replace(/\s+/g, ' ').trim().slice(0, 80), license: m.LicenseShortName?.value ?? '', w: i.width, h: i.height }; }).filter((x) => /^(CC|Public|PD)/i.test(x.license) && x.author && x.w >= 800);
  fs.writeFileSync(FILE, JSON.stringify(out, null, 1));
  await new Promise((x) => setTimeout(x, 5000));
}
for (const k in out) console.log(k.padEnd(26), out[k].map((x) => x.file.slice(5, 55)).join(' | '));
