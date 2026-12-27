"""Trains the chosen configuration and writes the file the app loads: assets/ai/search_model.bin

Layout: uint32 header length, JSON header (tokens, scores, owners, keyword postings, sizes), padding to 4 bytes,
int8 token vectors (tokens x dim), float32 scale per token, int8 passage vectors (passages x dim, unit length = 127).
"""
import json, struct, sys
import numpy as np, torch
sys.argv = [sys.argv[0], sys.argv[1]]
from train_retriever import *

CONFIG = dict(epochs=40, lr=1e-2, keep=0.0, tau=.07, rs=1)
KEYWORD_WEIGHT, DIM = .8, 128
E = base['emb'].astype(np.float32); w = np.exp(base['scores']); w = np.sqrt(w / w.sum())
m, loss = train(torch.tensor(pca(E, DIM, w).astype(np.float32)), **CONFIG)
W = m.e.detach().cpu().numpy()
scale = np.abs(W).max(1) / 127 + 1e-9
W8 = np.round(W / scale[:, None]).clip(-127, 127).astype(np.int8)
q = Bag(torch.tensor(W8 * scale[:, None], dtype=torch.float32)).to(dev)
Pv = embed(q, P); P8 = np.round(Pv * 127).astype(np.int8)
post = {}
for word in df:
    idf = math.log(1 + (len(K) - df[word] + .5) / (df[word] + .5)); post[word] = []
    for n, tf in enumerate(tfs):
        f = tf.get(word, 0)
        if f: post[word] += [n, round(idf * f * 2.2 / (f + 1.2 * (.25 + .75 * len(docs[n]) / avg)), 2)]
head = json.dumps(dict(version=1, dim=DIM, tokens=tokens, scores=[round(float(s), 2) for s in base['scores']], owner=owner.tolist(), ids=ids, postings=post, keyword_weight=KEYWORD_WEIGHT), ensure_ascii=False, separators=(',', ':')).encode()
head += b' ' * (-(len(head) + 4) % 4)
with open('assets/ai/search_model.bin', 'wb') as f:
    f.write(struct.pack('<I', len(head)) + head + W8.tobytes())
    f.write(b'\0' * (-W8.size % 4)); f.write(scale.astype('<f4').tobytes()); f.write(P8.tobytes())
# the same numbers again, from the exported parts only
tk = Tokeniser({t: round(float(s), 2) for t, s in zip(tokens, base['scores'])})
def vec(t):
    i = tk.ids(t)
    if not i: return np.zeros(DIM)
    v = (W8[i] * scale[i][:, None]).mean(0); return v / (np.linalg.norm(v) + 1e-9)
def kw(t):
    s = np.zeros(len(K))
    for x in set(stems(t)):
        p = post.get(x, [])
        for a in range(0, len(p), 2): s[p[a]] += p[a + 1]
    return s
def score(t):
    d = np.full(len(K), -1.0); np.maximum.at(d, owner, P8.astype(np.float32) @ vec(t) / 127); s = kw(t)
    return d + KEYWORD_WEIGHT * s / (s + 8)
res = {}
S_ = np.stack([score(x['query']) for x in evals]); report('exported int8 model + keywords', S_, res)
report('exported int8 model alone', np.stack([score(x['query']) - KEYWORD_WEIGHT * (lambda s: s / (s + 8))(kw(x['query'])) for x in evals]), res)
res['config'] = CONFIG | dict(keyword_weight=KEYWORD_WEIGHT, dim=DIM, tokens=len(tokens), passages=len(P), training_texts=len(P), final_loss=round(loss, 3))
json.dump(res, open('ai/training/final_model.json', 'w'), indent=1)
misses = [dict(id=x['id'], query=x['query'], top=[ids[i] for i in np.argsort(-s)[:5]], wanted=x['relevant']) for x, s in zip(evals, S_) if not any(ids[i] in x['relevant'] for i in np.argsort(-s)[:3])]
json.dump(misses, open('ai/evaluation/retrieval_misses.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
for x in misses: print(x['id'], x['query'], x['top'])
json.dump([dict(query=x['query'], tokens=tk.ids(x['query']), top=[ids[i] for i in np.argsort(-s)[:5]], score=round(float(s.max()), 3)) for x, s in list(zip(evals, S_))[::4]], open('test/fixtures/search_parity.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
