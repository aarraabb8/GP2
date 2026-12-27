"""Fine-tunes the pruned static embedding table for JordanSide search and compares it with baselines.

python ai/training/train_retriever.py <work dir> [--final]
Model choice uses only the 'dev' questions; 'test' is reported once per configuration.
"""
import json, math, random, sys, time
import numpy as np
import torch
import torch.nn.functional as F
from text import normalise, Tokeniser

work = sys.argv[1]
AR = lambda s: any('\u0621' <= c <= '\u064a' for c in s)
base = np.load(work + '/base.npz')
tokens = [str(t) for t in base['tokens']]
tok = Tokeniser(dict(zip(tokens, map(float, base['scores']))))
K = json.load(open('assets/ai/knowledge.json', encoding='utf-8'))
ids = [r['id'] for r in K]; pos = {i: n for n, i in enumerate(ids)}
seed = [json.loads(l) for l in open('ai/training/seed_queries.jsonl', encoding='utf-8')]
evals = json.load(open('ai/evaluation/retrieval_eval.json', encoding='utf-8'))
dev = 'cuda' if torch.cuda.is_available() else 'cpu'

# --- what one record is searched by: several short texts, best match counts
GOV = {}
def passages(r):
    out = [r['en'], r['ar'], r['en'] + '. ' + r['de'], r['ar'] + '. ' + r['da']]
    if r.get('op'): out.append(r['op'])
    if r.get('tags'): out.append(' '.join(r['tags']) + ' ' + r.get('g', ''))
    return out
P, owner = [], []
for n, r in enumerate(K):
    for t in passages(r): P.append(t); owner.append(n)
for s in seed: P.append(s['query']); owner.append(pos[s['id']])
owner = np.array(owner)

def metrics(score, split, lang=None):
    r1 = r3 = r5 = mrr = n = 0
    for q, s in zip(evals, score):
        if q['split'] != split or (lang and q['lang'] != lang): continue
        order = np.argsort(-s)[:10]; n += 1
        rank = next((k for k, i in enumerate(order) if ids[i] in q['relevant']), 99)
        r1 += rank < 1; r3 += rank < 3; r5 += rank < 5; mrr += 1 / (rank + 1) if rank < 10 else 0
    return dict(hit1=round(r1 / n, 3), hit3=round(r3 / n, 3), hit5=round(r5 / n, 3), mrr=round(mrr / n, 3), n=n)

def report(name, score, results):
    results[name] = {s: metrics(score, s) for s in ('dev', 'test')} | {'test_ar': metrics(score, 'test', 'ar'), 'test_en': metrics(score, 'test', 'en')}
    print(name.ljust(34), 'dev', results[name]['dev'], 'test', results[name]['test'])

# --- keyword baseline (BM25 with light Arabic prefix stripping), one document per record
STOP = set('the a an of to in on for and or is are i my me we can do how what where with at it from that this which any some near in by be you'.split() + 'في من على الي عن مع شو وين كيف هل انا بدي بدنا ممكن او و يا هو هي هذا هاد هاي اشي كل لو'.split())
def stems(t):
    out = []
    for w in normalise(t).split():
        if w in STOP: continue
        if AR(w):
            for p in ('وال', 'بال', 'عال', 'لل', 'ال', 'ب', 'ع', 'و', 'ل'):
                if w.startswith(p) and len(w) - len(p) >= 3: w = w[len(p):]; break
            for p in ('ات', 'ين', 'ه', 'ي'):
                if w.endswith(p) and len(w) - len(p) >= 3: w = w[:-len(p)]; break
        else:
            for p in ('ing', 'es', 's', 'ed'):
                if w.endswith(p) and len(w) - len(p) >= 3: w = w[:-len(p)]; break
        out.append(w)
    return out
docs = [[] for _ in K]
for t, o in zip(P, owner): docs[o] += stems(t)
df = {}
for d in docs:
    for w in set(d): df[w] = df.get(w, 0) + 1
avg = sum(map(len, docs)) / len(docs)
tfs = [{w: d.count(w) for w in set(d)} for d in docs]
def bm25(q):
    s = np.zeros(len(K))
    for w in set(stems(q)):
        if w not in df: continue
        idf = math.log(1 + (len(K) - df[w] + .5) / (df[w] + .5))
        for n, tf in enumerate(tfs):
            f = tf.get(w, 0)
            if f: s[n] += idf * f * 2.2 / (f + 1.2 * (.25 + .75 * len(docs[n]) / avg))
    return s

def maxsim(Qv, Pv):
    s = Qv @ Pv.T; out = np.full((len(Qv), len(K)), -1.0)
    np.maximum.at(out.T, owner, s.T)
    return out
def hybrid(dense, sparse, a): return dense + a * sparse / (sparse + 8)

class Bag(torch.nn.Module):
    def __init__(self, emb):
        super().__init__(); self.e = torch.nn.Parameter(emb.clone())
    def forward(self, batch):
        flat = torch.tensor([i for b in batch for i in (b or [0])], device=self.e.device)
        off = torch.tensor(np.cumsum([0] + [max(1, len(b)) for b in batch[:-1]]), device=self.e.device)
        return F.normalize(F.embedding_bag(flat, self.e, off, mode='mean'), dim=1)

def embed(model, texts):
    with torch.no_grad(): return model([tok.ids(t) for t in texts]).cpu().numpy()

WRAP_AR = ['وين {}', 'بدي {}', 'بدنا {}', 'في {}', 'شو في {}', '{} بالاردن', 'ممكن {}', '{}؟', 'احسن {}', 'دلني على {}']
WRAP_EN = ['where is {}', 'i want {}', 'we would like {}', '{} in jordan', 'any {}', 'best {}', 'show me {}', '{} please', 'looking for {}']
def augment(q, rng):
    w = q.split()
    if len(w) > 3 and rng.random() < .35: w.pop(rng.randrange(len(w)))
    if len(w) > 2 and rng.random() < .15: rng.shuffle(w)
    q = ' '.join(w)
    return rng.choice(WRAP_AR if AR(q) else WRAP_EN).format(q) if rng.random() < .35 else q

def train(E0, epochs, lr, keep, tau, rs, only=None):
    """Contrastive: a question must be closer to texts of its own record than to other records' texts."""
    torch.manual_seed(rs); rng = random.Random(rs)
    m = Bag(E0).to(dev); start = m.e.detach().clone(); opt = torch.optim.Adam([m.e], lr=lr)
    by = {}
    for t, o in zip(P, owner): by.setdefault(int(o), []).append(t)
    recs = list(by)
    for ep in range(epochs):
        rng.shuffle(recs); items = []
        for o in recs:
            for t in by[o]:
                other = rng.choice([x for x in by[o] if x != t]); items.append((t, other, o))
        rng.shuffle(items)
        for b in range(0, len(items), 256):
            part = items[b:b + 256]
            a = m([tok.ids(augment(x[0], rng)) for x in part]); p = m([tok.ids(x[1]) for x in part])
            own = torch.tensor([x[2] for x in part], device=dev); same = own[:, None] == own[None]
            s = a @ p.T / tau; pos_ = torch.eye(len(part), dtype=torch.bool, device=dev)
            s = s.masked_fill(same & ~pos_, -1e4)
            loss = (F.cross_entropy(s, torch.arange(len(part), device=dev)) + F.cross_entropy(s.T, torch.arange(len(part), device=dev))) / 2
            loss = loss + keep * ((m.e - start) ** 2).sum(1).mean() * 100
            opt.zero_grad(); loss.backward(); opt.step()
    return m, float(loss)

def pca(E, d, w):
    c = (E * w[:, None]).T @ E; val, vec = np.linalg.eigh(c); return E @ vec[:, ::-1][:, :d]

if __name__ == '__main__':
    results, Q = {}, [q['query'] for q in evals]
    sp = np.stack([bm25(q) for q in Q]); report('keywords (BM25)', sp, results)
    E = base['emb'].astype(np.float32); w = np.exp(base['scores']); w = np.sqrt(w / w.sum())
    m0 = Bag(torch.tensor(E)).to(dev); d0 = maxsim(embed(m0, Q), embed(m0, P)); report('potion, not trained, 256d', d0, results)
    report('potion + keywords', hybrid(d0, sp, .5), results)
    Ed = pca(E, 128, w).astype(np.float32); m1 = Bag(torch.tensor(Ed)).to(dev); report('potion, not trained, 128d', maxsim(embed(m1, Q), embed(m1, P)), results)
    for epochs, lr, keep, tau in [(4, 2e-3, 0, .07), (10, 2e-3, 0, .07), (10, 2e-3, .02, .07), (20, 1e-3, .02, .05), (20, 3e-3, .05, .05)]:
        t = time.time(); m, loss = train(torch.tensor(Ed), epochs, lr, keep, tau, 1)
        d = maxsim(embed(m, Q), embed(m, P)); n = f'trained 128d e{epochs} lr{lr} k{keep} t{tau}'
        report(n, d, results); report(n + ' +kw', hybrid(d, sp, .5), results); print('   loss', round(loss, 3), 'sec', round(time.time() - t, 1))
    json.dump(results, open('ai/training/experiments.json', 'w'), indent=1)
