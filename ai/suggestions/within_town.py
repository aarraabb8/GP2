"""Would the model also order the places inside one town better than the planner?
Only the test travellers, the places of one town at a time."""
import json
import numpy as np, torch
import train as T

j = json.load(open(T.APP)); w = [torch.tensor(x) for x in j['weights']]
m = T.net(w[0].shape[0] if len(w) == 4 else 0); m.load_state_dict(dict(zip(m.state_dict(), w)))


def inside(part, seed):
    out = []
    for q in T.real(part, 6, seed):
        for town in {T.spot[p]['planner_town'] for p in q[1]}:
            keep = [i for i, p in enumerate(q[1]) if T.spot[p]['planner_town'] == town]
            y = [q[2][i] for i in keep]
            if len(keep) > 3 and 0 < sum(y) < len(y): out.append((q[0], [q[1][i] for i in keep], y, q[3]))
    return out


def wish(q):
    """Ranker.interestMatch: what the traveller asked for in words weighs more than what photo trips suggest."""
    want = set(q[0]['interests']); n = [len(want & set(T.spot[p]['tags'])) for p in q[1]]
    return np.array([.5 if not want else 0 if k == 0 else min(1, .5 + .5 * k / len(want)) for k in n])


WISH = 2  # the same number as in Ranker.sortInTown
model = T.by_model(m)
def with_wish(k): return lambda q: model(q) + k * wish(q)


def one(score, q):  # share of the visited places in the first 3 of the town
    y = np.array(q[2]); return y[np.argsort(-np.asarray(score(q)), kind='stable')][:3].sum() / min(3, y.sum())


rng = np.random.default_rng(1)
val = inside('val', 2)
print('validation, weight of the wish:', {k: round(float(np.mean([one(with_wish(k), q) for q in val])), 3) for k in (0, 1, 2, 3, 4)}, 'planner rule', round(float(np.mean([one(T.before, q) for q in val])), 3))
qs = inside('test', 5); g = np.array([q[3] for q in qs])
s = {n: np.array([one(f, q) for q in qs]) for n, f in (('model', with_wish(WISH)), ('model without the wish', model), ('planner rule', T.before), ('most visited', T.popular))}
print(len(qs), 'questions', {k: round(float(v.mean()), 3) for k, v in s.items()})
d = s['model'] - s['planner rule']; per = {i: d[g == i] for i in np.unique(g)}
b = [np.concatenate([per[i] for i in rng.choice(list(per), len(per))]).mean() for _ in range(1000)]
print('gain over the planner rule, 95% range', np.quantile(b, [.025, .975]).round(3))
