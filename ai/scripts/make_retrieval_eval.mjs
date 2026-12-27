// Turns retrieval_queries.txt into retrieval_eval.json; stops if a question is also a training query.
import fs from 'node:fs';
const read = (p) => JSON.parse(fs.readFileSync(p, 'utf8'));
const ids = new Set([...read('ai/datasets/places.json'), ...read('ai/datasets/guides.json')].map((x) => x.id));
const seed = new Set(fs.readFileSync('ai/training/seed_queries.jsonl', 'utf8').trim().split('\n').map((l) => JSON.parse(l).query.toLowerCase().trim()));
const out = []; let bad = 0;
for (const l of fs.readFileSync('ai/evaluation/retrieval_queries.txt', 'utf8').split('\n')) {
  if (!l.trim() || l[0] === '#') continue;
  const [query, r] = l.split(' | '), relevant = r.trim().split(' ');
  for (const i of relevant) if (!ids.has(i)) { console.log('unknown id', i); bad++; }
  if (seed.has(query.toLowerCase().trim())) { console.log('also a training query:', query); bad++; }
  const n = out.length + 1;
  out.push({ id: 'R' + String(n).padStart(3, '0'), query, lang: /[\u0600-\u06ff]/.test(query) ? 'ar' : 'en', split: n % 3 ? 'test' : 'dev', relevant });
}
if (bad) process.exit(1);
fs.writeFileSync('ai/evaluation/retrieval_eval.json', JSON.stringify(out, null, 1));
console.log(out.length, 'questions,', out.filter((x) => x.split === 'dev').length, 'dev');
