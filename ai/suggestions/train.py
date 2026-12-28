"""Trains the suggestion model and compares it with what the app did before.

    python train.py                 choose settings on validation trips, test once
    python train.py answers.jsonl   also learn from exported answers of travellers

Travellers are split 70/15/15: nobody is in two parts. The new model replaces
assets/ai/suggestion_model.json only when it is better on the test trips and
no worse on the test answers (see gate()).
"""
import collections, json, math, os, random, sys
import numpy as np, torch
from features import INTERESTS, NAMES, TOWNS, features

random.seed(3); np.random.seed(3); torch.manual_seed(3)
OUT = os.environ.get('SUGGESTION_OUT')  # a folder for trying things out; the app is then left alone
APP = 'assets/ai/suggestion_model.json'
rows = [json.loads(l) for l in open('ai/suggestions/data/real_trips.jsonl')]
made = [json.loads(l) for l in open('ai/suggestions/data/generated_choices.jsonl')]
answers = [a for a in map(json.loads, open(sys.argv[1])) if not a.get('test')] if len(sys.argv) > 1 else []  # test accounts teach nothing
places = json.load(open('ai/datasets/places.json', encoding='utf8'))
places = places.get('places', places) if isinstance(places, dict) else places
spot = {p['id']: p for p in places if p['planner_town'] and p['category'] not in ('food', 'shop', 'route', 'event')}
part = lambda t: 'train' if t['group'] % 20 < 14 else 'val' if t['group'] % 20 < 17 else 'test'
seen_ids = {p for t in rows for p in t['places']} & set(spot)
pool = sorted(seen_ids)  # places a photo can show; the others have no evidence either way

# How many training travellers were at each place, 0..1 on a log scale.
who = collections.defaultdict(set)
for t in rows:
    if part(t) == 'train':
        for p in t['places']: who[p].add(t['group'])
top = max(map(len, who.values()))
def pop(p, without=None):
    return math.log1p(len(who[p]) - (without in who[p])) / math.log1p(top)
base = {i: np.mean([i in spot[p]['tags'] for p in pool]) for i in INTERESTS}
hard = lambda p: p['accessibility'] == 'Hard walking'


def item(pid, group=None):
    p = spot[pid]
    return {'kind': 'place', 'tags': [t for t in p['tags'] if t in INTERESTS], 'town': p['planner_town'], 'hours': (p['duration_minutes'] if isinstance(p['duration_minutes'], (int, float)) else 90) / 60,
            'price': None, 'pop': pop(pid, group), 'hard': hard(p)}


def question(t, rng, cold):
    """Hides part of a real trip. The rest gives the towns and interests already known."""
    ps = [p for p in t['places'] if p in spot]
    if len(ps) < 2: return None
    k = 0 if cold else rng.randint(1, len(ps) - 1)
    order = ps[:]; rng.shuffle(order)
    known, hidden = order[:k], order[k:]
    likes = collections.Counter(x for p in known for x in spot[p]['tags'] if x in base)
    want = [i for i, n in sorted(likes.items(), key=lambda kv: -(kv[1] / k - base[kv[0]])) if n / k > base[i]][:rng.randint(1, 3)] if k else []
    trip = {'days': t['days'], 'month': t['month'], 'people': 2, 'kids': False, 'budget': None, 'interests': want, 'arrival': spot[ps[0]]['planner_town'] if not cold else 'amman', 'route': sorted({spot[p]['planner_town'] for p in known})}
    options = [p for p in pool if p not in known]
    return trip, options, [p in hidden for p in options], t['group']


def real(name, times, seed):
    rng, out = random.Random(seed), []
    for t in rows:
        if part(t) != name: continue
        for n in range(times):
            q = question(t, rng, cold=rng.random() < .3)
            if q: out.append(q)
    return out


def tensor(q, own):  # own: leave the traveller's own visit out of the popularity
    return np.array([features(q[0], item(p, q[3] if own else None)) for p in q[1]], dtype=np.float32), np.array(q[2], dtype=np.float32)


def choice(m):  # a liked option comes before the others, a disliked one after them
    y = np.eye(len(m['offers']), dtype=np.float32)[m['chosen']]
    return np.array([features(m['trip'], o) for o in m['offers']], dtype=np.float32), y if m.get('liked', True) else 1 - y


def net(width, start=None):
    m = torch.nn.Sequential(torch.nn.Linear(len(NAMES), width), torch.nn.Tanh(), torch.nn.Linear(width, 1)) if width else torch.nn.Sequential(torch.nn.Linear(len(NAMES), 1))
    if start is not None: m.load_state_dict(start)
    return m


def loss(m, x, y):  # the visited ones should come before the others
    s = m(x).squeeze(-1).log_softmax(-1)
    return -(s * y / y.sum(-1, keepdim=True)).sum(-1).mean()


def batches(data, size):
    by = collections.defaultdict(list)
    for x, y in data: by[len(y)].append((x, y))
    for g in by.values():
        random.shuffle(g)
        for i in range(0, len(g), size):
            yield torch.tensor(np.stack([a for a, _ in g[i:i + size]])), torch.tensor(np.stack([b for _, b in g[i:i + size]]))


def measure(score, qs):
    """score(question) -> one number for each option"""
    hit, ndcg, first = [], [], []
    for q in qs:
        y = np.array(q[2]); order = np.argsort(-np.asarray(score(q)), kind='stable'); got = y[order]
        hit.append(got[:10].sum() / min(10, y.sum()))
        ndcg.append((got[:10] / np.log2(np.arange(2, 12))).sum() / (1 / np.log2(np.arange(2, 2 + min(10, y.sum())))).sum())
        first.append(got[:3].any())
    return {'found_in_first_10': round(float(np.mean(hit)), 4), 'ndcg_10': round(float(np.mean(ndcg)), 4), 'one_right_in_first_3': round(float(np.mean(first)), 4), 'n': len(qs)}


ready = {}


def by_model(m):
    def f(q):
        if id(q) not in ready: ready[id(q)] = torch.tensor(tensor(q, False)[0])
        with torch.no_grad(): return m(ready[id(q)]).squeeze(-1).numpy()
    return f


def before(q):
    """Ranker.place of the planner until now."""
    out = []
    for p in q[1]:
        s, want = spot[p], set(q[0]['interests'])
        n = len(want & set(s['tags']))
        fit = .5 if not want else 0 if n == 0 else min(1, .5 + .5 * n / len(want))
        out.append(.4 * fit + .5 + (.05 if 'hiddenGems' in want and 'hiddenGems' in s['tags'] else 0) + (.15 if p in HIGHLIGHT else 0))
    return out


HIGHLIGHT = set(json.load(open('ai/suggestions/data/highlights.json')))
popular = lambda q: [pop(p) for p in q[1]]


def picks(m, data):
    with torch.no_grad(): return round(float(np.mean([y[int(m(torch.tensor(x)).argmax())] > 0 for x, y in data])), 4) if data else 0.0


def main():
    train = [tensor(q, True) for q in real('train', 6, 1)]
    val, test = real('val', 6, 2), real('test', 6, 5)
    made_train, made_test = [choice(m) for m in made[:17000]], [choice(m) for m in made[18500:]]
    ans = [choice(a) for a in answers if a['person'] % 5]  # every fifth person is only for the check
    ans_test = [choice(a) for a in answers if a['person'] % 5 == 0]
    print(len(train), 'train questions,', len(val), 'val,', len(test), 'test')
    best, tried = None, []
    for width in (16,) if OUT else (0, 16, 32, 64):
        for decay in (1e-2, 1e-1):
            torch.manual_seed(3); random.seed(3)
            m = net(width); opt = torch.optim.AdamW(m.parameters(), 4e-3, weight_decay=decay); top_v, keep, at = 0, None, 0
            for epoch in range(60):
                a, b, c = list(batches(train, 64)), list(batches(made_train, 256)), list(batches(ans, 32))
                steps = [(x, y, 1.) for x, y in a] + [(x, y, .5) for x, y in b] + [(x, y, 1.) for x, y in c]
                random.shuffle(steps)
                for x, y, w in steps: opt.zero_grad(); (w * loss(m, x, y)).backward(); opt.step()
                if epoch % 3 != 2: continue
                v = measure(by_model(m), val)['ndcg_10']
                if v > top_v: top_v, keep, at = v, {k: t.clone() for k, t in m.state_dict().items()}, epoch
            m = net(width, keep)
            tried.append({'width': width, 'decay': decay, 'epoch': at, 'val': measure(by_model(m), val), 'generated_right': picks(m, made_test)})
            print(tried[-1], flush=True)
            if best is None or top_v > best[0]: best = (top_v, m, width)
    m = best[1]
    cold, warm = [q for q in test if not q[0]['route']], [q for q in test if q[0]['route']]
    report = {'trips': {k: sum(part(t) == k for t in rows) for k in ('train', 'val', 'test')}, 'places_ranked': len(pool), 'chosen_width': best[2], 'tried': tried, 'test': {}}
    for name, qs in (('nothing known but days and month', cold), ('some places of the trip known', warm)):
        report['test'][name] = {'new model': measure(by_model(m), qs), 'most visited first': measure(popular, qs), 'planner rule until now': measure(before, qs)}
    rng = np.random.default_rng(1)
    a = np.array([measure(by_model(m), [q])['ndcg_10'] for q in test]); g = np.array([q[3] for q in test])
    for name, f in (('most visited first', popular), ('planner rule until now', before)):
        d = a - np.array([measure(f, [q])['ndcg_10'] for q in test]); ids = np.unique(g); per = {i: d[g == i] for i in ids}
        boot = [np.concatenate([per[i] for i in rng.choice(ids, len(ids))]).mean() for _ in range(1000)]
        report['test'][f'gain over {name}, 95% range'] = [round(float(d.mean()), 4), *(round(float(np.quantile(boot, x)), 4) for x in (.025, .975))]
    report['generated only: right choice of 8 (chance is 0.125)'] = picks(m, made_test)
    if ans_test: report['answers: right choice'] = picks(m, ans_test)
    print(json.dumps(report['test'], indent=1), report['generated only: right choice of 8 (chance is 0.125)'])
    w = [t.numpy().round(5).tolist() for t in m.state_dict().values()]
    towns = {t: max([pop(p) for p in pool if spot[p]['planner_town'] == t] or [0]) for t in TOWNS}
    out = {'version': 1, 'names': NAMES, 'weights': w, 'pop': {p: round(pop(p), 4) for p in pool}, 'town_pop': {t: round(v, 4) for t, v in towns.items()}, 'trips': len(rows)}
    if gate(m, test, ans_test):
        if OUT:
            json.dump(out, open(f'{OUT}/suggestion_model.json', 'w'), separators=(',', ':')); print('saved in', OUT); return
        json.dump(out, open(APP, 'w'), separators=(',', ':'))
        json.dump(report, open('ai/suggestions/results.json', 'w'), indent=1)
        checks = [(q[0], item(q[1][3])) for q in test[:15]] + [(x['trip'], x['offers'][0]) for x in made[18500:18515]]
        with torch.no_grad():
            json.dump([{'trip': t, 'item': i, 'score': round(float(m(torch.tensor([[float(v) for v in features(t, i)]]))), 4)} for t, i in checks], open('test/fixtures/suggestion_parity.json', 'w'))
        print('saved', os.path.getsize(APP), 'bytes')
    else: print('NOT saved: the model in the app is as good or better')


def gate(m, test, ans):
    if not os.path.exists(APP): return True
    old = json.load(open(APP))
    if old['names'] != NAMES or len(old['weights']) not in (2, 4): return True
    w = [torch.tensor(x) for x in old['weights']]
    o = net(w[0].shape[0] if len(w) == 4 else 0); o.load_state_dict(dict(zip(o.state_dict(), w)))
    a, b = measure(by_model(m), test)['ndcg_10'], measure(by_model(o), test)['ndcg_10']
    print('new', a, 'in the app', b, 'answers', (picks(m, ans), picks(o, ans)) if ans else 'none')
    # Few answers say little: then the real trips decide. With enough of them the
    # answers must be clearly better (over 2 standard errors) and the trips about as good.
    if len(ans) < 200: return a > b
    return picks(m, ans) - picks(o, ans) > 1 / math.sqrt(len(ans)) and a > b - .01


if __name__ == '__main__': main()
