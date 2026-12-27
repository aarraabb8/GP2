// Downloads the Wikivoyage (CC BY-SA 4.0) articles about Jordan through the
// public MediaWiki API, and lists every listing template in them.
// Run from the repository root: node ai/scripts/fetch_wikivoyage.mjs
import fs from 'node:fs';
const OUT = 'ai/sources/wikivoyage';
const UA = { 'User-Agent': 'jordan-tourism-research/1.0 (student project)' };
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const api = async (q) => {
  for (let i = 0; i < 6; i++) {
    await wait(1500);
    const r = await fetch('https://en.wikivoyage.org/w/api.php?format=json&formatversion=2&maxlag=5&' + new URLSearchParams(q), { headers: UA });
    if (r.ok) return r.json();
    if (r.status !== 429 && r.status < 500) throw new Error(String(r.status));
    await wait(1000 * Math.max(Number(r.headers.get('retry-after')) || 0, 10 * 2 ** i));
  }
  throw new Error('the server asks us to stop');
};
const titles = new Set(['Jordan']);
const queue = ['Category:Jordan'];
const seen = new Set();
while (queue.length) {
  const c = queue.shift();
  if (seen.has(c)) continue;
  seen.add(c);
  const d = await api({ action: 'query', list: 'categorymembers', cmtitle: c, cmlimit: '200' });
  for (const m of d.query?.categorymembers ?? []) m.ns === 14 ? queue.push(m.title) : m.ns === 0 && titles.add(m.title);
}
const listings = [];
const pages = [];
const docs = [];
const all = [...titles];
for (let i = 0; i < all.length; i += 20) {
  const d = await api({ action: 'query', titles: all.slice(i, i + 20).join('|'), prop: 'revisions', rvprop: 'content|ids', rvslots: 'main', redirects: '1' });
  for (const p of d.query.pages) if (p.revisions) docs.push({ title: p.title, revid: p.revisions[0].revid, text: p.revisions[0].slots.main.content });
}
for (const { title, revid, text } of docs) {
  fs.writeFileSync(`${OUT}/${title.replace(/[^\w-]+/g, '_')}.wiki`, text);
  pages.push({ title, revid, url: `https://en.wikivoyage.org/w/index.php?oldid=${revid}`, bytes: text.length });
  for (const m of text.matchAll(/\{\{\s*(see|do|buy|eat|drink|sleep|listing|go)\s*\n?\s*\|([\s\S]*?)\n?\}\}(?=\s|$|\.|,)/gi)) {
    const o = { page: title, type: m[1].toLowerCase() };
    for (const kv of m[2].split(/\|(?=\s*[a-z]+\s*=)/)) {
      const i = kv.indexOf('=');
      if (i > 0 && kv.slice(i + 1).trim()) o[kv.slice(0, i).trim()] = kv.slice(i + 1).trim();
    }
    listings.push(o);
  }
}
fs.writeFileSync(`${OUT}/pages.json`, JSON.stringify(pages, null, 1));
fs.writeFileSync(`${OUT}/listings.json`, JSON.stringify(listings, null, 1));
const n = {};
for (const l of listings) n[l.page] = (n[l.page] ?? 0) + 1;
console.log(pages.length, 'pages', listings.length, 'listings', n);
