"""Second round: a large transformer as reference, a higher learning rate, and distillation from that transformer."""
import json, sys, time
import numpy as np, torch
import torch.nn.functional as F
sys.argv = [sys.argv[0], sys.argv[1]]
from train_retriever import *
from sentence_transformers import SentenceTransformer
results = json.load(open('ai/training/experiments.json'))
Q = [q['query'] for q in evals]; sp = np.stack([bm25(q) for q in Q])
T = SentenceTransformer('intfloat/multilingual-e5-small', device=dev)
enc = lambda x, p: T.encode([p + t for t in x], normalize_embeddings=True, batch_size=128)
tp, tq = enc(P, 'passage: '), enc(Q, 'query: ')
d = maxsim(tq, tp); report('e5-small transformer (118M params)', d, results); report('e5-small + keywords', hybrid(d * 3, sp, .5), results)
E = base['emb'].astype(np.float32); w = np.exp(base['scores']); w = np.sqrt(w / w.sum()); Ed = pca(E, 128, w).astype(np.float32)
for epochs, lr, keep, tau in [(20, 1e-2, .01, .05), (30, 6e-3, .02, .05), (40, 1e-2, .0, .07)]:
    for rs in (1, 2):
        m, loss = train(torch.tensor(Ed), epochs, lr, keep, tau, rs); d = maxsim(embed(m, Q), embed(m, P)); n = f'trained 128d e{epochs} lr{lr} k{keep} t{tau} s{rs}'
        report(n, d, results)
        for a in (.3, .5, .8): report(n + f' +kw{a}', hybrid(d, sp, a), results)
json.dump(results, open('ai/training/experiments.json', 'w'), indent=1)
