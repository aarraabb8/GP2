"""GENERATED examples: a traveller with a budget choosing between trips,
activities and food. Nobody made these choices. They teach the model what real
photo trips cannot show (money, group size, children), from the assumptions
written here. Results on them only say that the model learned the assumptions.
"""
import json, math, random
from features import INTERESTS, TOWNS, km

random.seed(11)
OUT = ('nature', 'hiking', 'desert')
places = json.load(open('ai/datasets/places.json', encoding='utf8'))
places = places.get('places', places) if isinstance(places, dict) else places
town_tags = {t: [[x for x in p['tags'] if x in INTERESTS] for p in places if p['planner_town'] == t] for t in TOWNS}
# ASSUMPTION: usual price for each person in JOD, and hours, by kind.
PRICE = {'trip': (35, .55, (3, 10)), 'activity': (10, .7, (2, 8)), 'food': (8, .45, (1, 2))}


def offer():
    kind = random.choices(list(PRICE), (5, 3, 2))[0]
    town = random.choice(list(TOWNS))
    mid, spread, hours = PRICE[kind]
    tags = ['food', 'culture'] if kind == 'food' else random.choice([t for t in town_tags[town] if t] or [['nature']])
    price = None if random.random() < .05 else 0 if kind == 'activity' and random.random() < .15 else round(mid * math.exp(random.gauss(0, spread)))
    return {'kind': kind, 'town': town, 'tags': tags, 'hours': round(random.uniform(*hours), 1), 'price': price, 'hard': 'hiking' in tags and random.random() < .35, 'pop': 0}


def traveller():
    days = random.choices(range(1, 11), (8, 12, 16, 14, 12, 10, 10, 6, 4, 4))[0]
    people = random.choices(range(1, 11), (20, 36, 10, 14, 7, 5, 2, 3, 1, 2))[0]
    # ASSUMPTION: what a person has for guided things and food in one day.
    budget = None if random.random() < .3 else round(days * people * 28 * math.exp(random.gauss(0, .7)))
    return {'days': days, 'month': random.randint(0, 12), 'people': people, 'kids': people > 2 and random.random() < .4, 'budget': budget,
            'interests': random.sample(INTERESTS, random.choices((0, 1, 2, 3), (15, 35, 35, 15))[0]), 'arrival': random.choices(list(TOWNS), [12 if t == 'amman' else 3 if t == 'aqaba' else .5 for t in TOWNS])[0],
            'route': random.sample(list(TOWNS), random.randint(0, min(3, days)))}


def worth(t, o):
    """ASSUMPTION: how much this traveller likes this offer."""
    want = set(t['interests'])
    v = 2.4 * (len(want & set(o['tags'])) / len(want) if want else 0)
    if t['budget'] and o['price'] is not None:
        share = o['price'] * t['people'] / t['budget']
        v -= 1.6 * share + (4 if share > 1 else 0)
    if o['price'] is None: v -= .5
    if t['route']: v -= min(km(TOWNS[r], TOWNS[o['town']]) for r in t['route']) / 60
    v -= km(TOWNS[t['arrival']], TOWNS[o['town']]) / 120 / t['days']
    if o['hours'] > 8 * t['days'] * .8: v -= .8
    if t['month'] in (12, 1, 2) and set(o['tags']) & set(OUT): v -= .8
    if t['month'] in (6, 7, 8) and set(o['tags']) & set(OUT): v -= .6
    if t['kids'] and o['hard']: v -= 3
    return v


best = 0
with open('ai/suggestions/data/generated_choices.jsonl', 'w', newline='\n') as f:
    for n in range(20000):
        t, offers = traveller(), [offer() for _ in range(8)]
        gumbel = [worth(t, o) - math.log(-math.log(random.random())) for o in offers]
        best += gumbel.index(max(gumbel)) == max(range(8), key=lambda i: worth(t, offers[i]))
        f.write(json.dumps({'generated': True, 'trip': t, 'offers': offers, 'chosen': gumbel.index(max(gumbel))}) + '\n')
print('20000 generated choices; knowing the assumptions exactly gets', best / 20000, 'right, because the choices have chance in them')
