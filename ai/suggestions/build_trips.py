"""Turns raw dated positions into anonymous trips: which of our places one
visitor was at, in which month and for how many days.

    python build_trips.py D:/jordanside-ai-data

Raw files (never in the repository) come from collect_flickr.py and
collect_inaturalist.py. No name, user id, date or position is written: a trip is
its month, its length and the ids of our places. Trips that only one or two
places can describe add nothing and are dropped.
"""
import collections, datetime as dt, glob, json, math, random, sys

RAW = sys.argv[1]
places = json.load(open('ai/datasets/places.json', encoding='utf8'))
places = places.get('places', places) if isinstance(places, dict) else places
# Evenings and classes: a photo there says nothing about them.
NO_SPOT = {'petra-by-night', 'gilgamesh-arts', 'beit-sitti', 'cycling-jordan', 'umm-qais-local-cooking'}
spots = [p for p in places if isinstance(p['latitude'], (int, float)) and p['category'] not in ('food', 'shop', 'route', 'event') and p['id'] not in NO_SPOT]
border = json.load(open(f'{RAW}/jordan.json'))
WIDE = {'nature', 'activity', 'experience', 'beach', 'village'}


def reach(p):
    '''How far from its point a photo still counts, in km.'''
    if 'museum' in p['id'] or p['category'] == 'museum': return .12
    return 2.5 if p['category'] in WIDE else .8


def km(a, b, c, d):
    x = math.radians(d - b) * math.cos(math.radians((a + c) / 2))
    return 6371 * math.hypot(x, math.radians(c - a))


def inside(lat, lon):
    hit = False
    for ring in border:
        for (x1, y1), (x2, y2) in zip(ring, ring[1:]):
            if (y1 > lat) != (y2 > lat) and lon < (x2 - x1) * (lat - y1) / (y2 - y1) + x1:
                hit = not hit
    return hit


grid = collections.defaultdict(list)
for i, p in enumerate(spots):
    for a in range(-1, 2):
        for b in range(-1, 2):
            grid[int(p['latitude'] * 20) + a, int(p['longitude'] * 20) + b].append(i)


def nearest(lat, lon):
    best = min(((km(lat, lon, spots[i]['latitude'], spots[i]['longitude']), i) for i in grid[int(lat * 20), int(lon * 20)]), default=None)
    if best is None or best[0] > reach(spots[best[1]]): return None
    return spots[best[1]]['id']


people = collections.defaultdict(list)
count = collections.Counter()


def add(source, who, day, lat, lon):
    count[source + ' rows'] += 1
    at = nearest(lat, lon)
    if at is None and not inside(lat, lon): return
    count[source + ' in Jordan'] += 1
    try: d = dt.date.fromisoformat(day[:10])
    except ValueError: return
    if not 2000 <= d.year <= 2026: return
    people[source, who].append((d, at))


for f in glob.glob(f'{RAW}/raw/fl/*.json'):
    for owner, taken, lat, lon, accuracy in json.load(open(f)):
        if int(accuracy or 0) >= 13: add('flickr', owner, taken or '', float(lat), float(lon))
for line in open(f'{RAW}/raw/inat.jsonl'):
    who, day, at, accuracy, hidden = json.loads(line)
    if hidden or (accuracy or 0) > 1000: continue
    lat, lon = at.split(',')
    add('inaturalist', who, day, float(lat), float(lon))

random.seed(7)
trips, group = [], 0
keys = sorted(people, key=str)
random.shuffle(keys)
for key in keys:
    rows = sorted(people[key], key=lambda r: r[0])
    group += 1
    count[key[0] + ' people'] += 1
    # Someone present on very many days lives here; their outings still count as short trips.
    runs, last = [], None
    for d, p in rows:
        if last is None or (d - last).days > 3: runs.append([])
        runs[-1].append((d, p)); last = d
    local = len({d for d, _ in rows}) > 45 or len(runs) > 6
    for run in runs[:40]:
        seen = list(dict.fromkeys(p for _, p in run if p))
        days = (run[-1][0] - run[0][0]).days + 1
        if len(seen) < 2 or days > 14: continue
        trips.append({'group': group, 'source': key[0], 'local': local, 'days': days, 'month': run[0][0].month, 'places': seen})
        count[key[0] + ' trips'] += 1
random.shuffle(trips)
ids = {g: i for i, g in enumerate(dict.fromkeys(t['group'] for t in trips))}
with open('ai/suggestions/data/real_trips.jsonl', 'w', encoding='utf8', newline='\n') as o:
    for t in trips:
        t['group'] = ids[t['group']]
        o.write(json.dumps(t) + '\n')
seen = collections.Counter(p for t in trips for p in t['places'])
info = {'counts': dict(count), 'trips': len(trips), 'travellers': len(ids), 'days': dict(sorted(collections.Counter(t['days'] for t in trips).items())),
        'places_seen': len(seen), 'spots': len(spots), 'most_visited': seen.most_common(25)}
json.dump(info, open('ai/suggestions/data/real_trips_summary.json', 'w'), indent=1)
print(json.dumps(info))
