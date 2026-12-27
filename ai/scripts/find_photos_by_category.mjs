// Photo candidates from Wikimedia Commons categories, for when its search is
// overloaded: node ai/scripts/find_photos_by_category.mjs <output.json>
import fs from 'node:fs';
const C = { 'qasr-hallabat': ['Qasr al-Hallabat', 'Hallabat'], 'petra-great-temple': ['Great Temple (Petra)', 'Great Temple, Petra'], humayma: ['Humeima', 'Humayma', 'Al-Humayma'], 'feynan-ecolodge': ['Feynan Ecolodge', 'Wadi Feynan'], 'lots-cave': ["Lot's Cave", 'Monastery of Saint Lot'], mutah: ["Mu'tah", 'Mutah', 'Al-Mazar al-Janubi'], 'petra-by-night': ['Petra by night', 'Petra at night'], 'khubtha-trail': ['Jabal al-Khubtha', 'Al-Khubtha'], 'cedar-pride': ['Cedar Pride', 'Cedar Pride (ship, 1964)'], 'rum-camel': ['Camels in Wadi Rum', 'Camels in Jordan'], 'rum-balloon': ['Hot air balloons in Jordan'], 'abu-jaber-house': ['Abu Jaber House', 'As-Salt Archaeological Museum', 'Historic Old Salt Museum'], 'wadi-numeira': ['Wadi Numeira'], 'wadi-ghuweir': ['Wadi Ghuweir', 'Wadi Ghweir'], sela: ["Sela (Edom)", "As-Sila', Tafilah", 'Sela, Jordan'], 'dukes-diwan': ["Duke's Diwan"], fuheis: ['Fuheis'], 'umm-ad-dami': ['Jabal Umm ad Dami'], 'tala-bay': ['Tala Bay'], 'afra-springs': ['Afra hot springs'] };
const out = {};
for (const [id, cats] of Object.entries(C)) {
  out[id] = [];
  for (const cat of cats) {
    const u = 'https://commons.wikimedia.org/w/api.php?' + new URLSearchParams({ action: 'query', format: 'json', formatversion: '2', generator: 'categorymembers', gcmtitle: 'Category:' + cat, gcmtype: 'file', gcmlimit: '20', prop: 'imageinfo', iiprop: 'url|size|extmetadata', iiurlwidth: '960' });
    const r = await fetch(u, { headers: { 'User-Agent': 'jordan-tourism-research/1.0 (student project)' } });
    await new Promise((x) => setTimeout(x, 6000));
    if (!r.ok) { console.log(cat, r.status); continue; }
    for (const p of (await r.json()).query?.pages ?? []) {
      const i = p.imageinfo?.[0], m = i?.extmetadata ?? {}, license = m.LicenseShortName?.value ?? '';
      if (!/^(CC0|CC BY|Public domain)/.test(license) || /NC|ND/.test(license) || !/\.jpe?g$/i.test(p.title) || i.width < 900 || i.width < i.height) continue;
      out[id].push({ file: p.title, url: i.thumburl.split('?')[0], page: i.descriptionurl, author: (m.Artist?.value ?? '').replace(/<[^>]*>/g, '').replace(/&amp;/g, '&').trim().slice(0, 80), license, w: i.width, h: i.height });
    }
    if (out[id].length) break;
  }
  out[id] = out[id].slice(0, 4);
  console.log(id, out[id].map((p) => p.file).join(' | '));
}
fs.writeFileSync(process.argv[2], JSON.stringify(out, null, 1) + '\n');
