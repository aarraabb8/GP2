// One-off lookup of coordinates and Arabic names in OpenStreetMap (ODbL) for
// places Wikivoyage has no position for. One request a second, as Nominatim asks.
// Results are checked by hand before they go into the dataset.
import fs from 'node:fs';
const Q = `Pella Tabaqat Fahl|Umm Qais archaeological|Dar As-Saraya Museum Irbid|Yarmouk Forest Reserve Jordan|Qasr al-Hallabat|Hammam as-Sarah|Shaumari Wildlife Reserve|Qasr Burqu|Azraq Wetland Reserve|Fuheis|Zai National Park Jordan|Wadi Shuaib|Souk Jara Amman|Wild Jordan Center|Paris Circle Jabal al-Weibdeh Amman|Duke's Diwan Amman|King Hussein Park Amman|Wadi Al Hidan|Wadi Mujib viewpoint|Bani Hamida Mukawir|Wadi Numeira|Feynan Ecolodge|Sela Tafilah|Afra hot springs|Hammamat Afra|Wadi Ghuweir|Buseira Tafilah|Jabal Haroun Petra|Petra Visitor Center|Jabal Umm ad Dami|Wadi Rum visitor center|Berenice Beach Club Aqaba|Japanese Garden Aqaba|Cedar Pride Aqaba|Aqaba Bird Observatory|Ajloun Cable Car|Souf Jerash|Barqash forest|Jerash Hippodrome|Tell Deir Alla|King Talal Dam|Ma'an railway station Hejaz|Humayma|Khirbet et-Tannur|Khirbet edh-Dharih|Rasoun Ajloun|Soap House Orjan|Iraq al-Amir Women Cooperative|Mosaic Institute Madaba|Beit Sitti Amman|Al Balad Theater Amman|Royal Botanic Garden Jordan|Qasr Tuba|Wadi Zarqa Ma'in|Aqaba South Beach|Rajef|Al Qadisiyah Tafilah`.split('|');
const out = {};
for (const q of Q) {
  await new Promise((r) => setTimeout(r, 1300));
  const r = await fetch('https://nominatim.openstreetmap.org/search?' + new URLSearchParams({ q, format: 'jsonv2', countrycodes: 'jo', limit: '2', namedetails: '1' }), { headers: { 'User-Agent': 'jordan-tourism-research/1.0 (student project)' } });
  if (!r.ok) { out[q] = r.status; continue; }
  out[q] = (await r.json()).map((x) => ({ lat: +(+x.lat).toFixed(4), lng: +(+x.lon).toFixed(4), type: x.type, ar: x.namedetails?.['name:ar'] ?? x.namedetails?.name, en: x.namedetails?.['name:en'], osm: `${x.osm_type}/${x.osm_id}` }));
}
fs.writeFileSync('ai/sources/osm_lookup.json', JSON.stringify(out, null, 1));
for (const [q, v] of Object.entries(out)) console.log(q, '=>', Array.isArray(v) ? v.map((x) => [x.lat, x.lng, x.type, x.en, x.ar].join(' ')).join(' ; ') : v);
