"""Cuts potion-multilingual-128M down to Arabic + English and merges spelling variants.

Tokens that become equal after normalise() (Amman/amman, أحلى/احلى) are merged into one row,
weighted by their unigram probability. Output: <work>/base.npz
"""
import json, math, re, sys
import numpy as np
from model2vec import StaticModel
from text import normalise, Tokeniser

work, n_ar, n_la = sys.argv[1], 14000, 22000
m = StaticModel.from_pretrained('minishlab/potion-multilingual-128M')
vocab = json.loads(m.tokenizer.to_str())['model']['vocab']
emb = np.asarray(m.embedding, dtype=np.float32)
if m.weights is not None:
    emb = emb * np.asarray(m.weights, dtype=np.float32)[:, None]
groups = {}
for i, (t, s) in enumerate(vocab):
    start = t.startswith('\u2581')
    body = t[1:] if start else t
    k = normalise(body)
    if not k or ' ' in k or len(k) != len(body) and not re.search('[\u0600-\u06ff]', body):
        continue
    k = ('_' if start else '') + k
    g = groups.setdefault(k, [0.0, np.zeros(emb.shape[1], np.float32)])
    p = math.exp(s)
    g[0] += p
    g[1] += p * emb[i]
rows = sorted(((k, math.log(g[0]), g[1] / g[0]) for k, g in groups.items()), key=lambda r: -r[1])
ar = [r for r in rows if re.search('[\u0621-\u064a]', r[0])]
la = [r for r in rows if not re.search('[\u0621-\u064a]', r[0])]
full = Tokeniser({r[0]: r[1] for r in rows})
names = [r[0] for r in rows]
need = set()
texts = [json.loads(l)['query'] for l in open('ai/training/seed_queries.jsonl', encoding='utf-8')]
for r in json.load(open('assets/ai/knowledge.json', encoding='utf-8')):
    texts += [r['en'], r['ar'], r['de'], r['da']]
for t in texts:
    need.update(names[i] for i in full.ids(t))
keep, seen = [], set()
for r in ar[:n_ar] + la[:n_la] + [r for r in rows if r[0] in need or len(r[0].strip('_')) <= 1]:
    if r[0] not in seen:
        seen.add(r[0]); keep.append(r)
np.savez(work + '/base.npz', tokens=np.array([r[0] for r in keep]), scores=np.array([r[1] for r in keep], np.float32), emb=np.stack([r[2] for r in keep]))
print('groups', len(rows), 'arabic', len(ar), 'latin', len(la), 'kept', len(keep))
