"""The numbers the suggestion model sees. lib/features/assistant/engine/suggestion_model.dart
has the same code in Dart: change both together (test/suggestion_model_test.dart compares them)."""
import math

INTERESTS = ['history', 'nature', 'hiking', 'food', 'culture', 'desert', 'hiddenGems', 'beaches', 'photography', 'relaxation']
KINDS = ['place', 'trip', 'activity', 'food']
TOWNS = {'amman': (31.9539, 35.9106), 'madaba': (31.7167, 35.7939), 'jerash': (32.2803, 35.8993), 'ajloun': (32.3326, 35.7517), 'deadSea': (31.7190, 35.5930),
         'karak': (31.1853, 35.7048), 'dana': (30.6747, 35.6130), 'wadiMusa': (30.3216, 35.4794), 'wadiRum': (29.5760, 35.4200), 'aqaba': (29.5320, 35.0063)}
NAMES = (['fit', 'open'] + [f'want_{i}' for i in INTERESTS] + [f'has_{i}' for i in INTERESTS]
         + ['far', 'far_per_day', 'near', 'known_route', 'days', 'pop', 'pop_days', 'long', 'winter_out', 'winter_warm', 'summer_out', 'summer_sea',
            'kids_hard', 'kids', 'people', 'share', 'over', 'priced', 'budget'] + [f'is_{k}' for k in KINDS])


def km(a, b):
    x = math.radians(b[1] - a[1]) * math.cos(math.radians((a[0] + b[0]) / 2))
    return 6371 * math.hypot(x, math.radians(b[0] - a[0]))


def features(trip, item):
    """trip: days, month (0 unknown), people, kids, budget (whole trip, JOD, or None), interests, arrival (town), route (towns)
    item: kind, tags, town, hours, price (each person, JOD, or None), pop (0..1), hard"""
    want, has = set(trip['interests']), set(item['tags'])
    at, days = TOWNS[item['town']], max(1, trip['days'])
    far = km(TOWNS[trip['arrival']], at) / 300
    route = [TOWNS[t] for t in trip['route']]
    near = min(km(r, at) for r in route) / 300 if route else 0
    out = bool(has & {'nature', 'hiking', 'desert'})
    warm, winter, summer = item['town'] in ('aqaba', 'deadSea', 'wadiRum'), trip['month'] in (12, 1, 2), trip['month'] in (6, 7, 8)
    share = item['price'] * trip['people'] / trip['budget'] if item['price'] is not None and trip['budget'] else 0
    return ([len(want & has) / len(want) if want else 0, 0 if want else 1]
            + [1 if i in want and i in has else 0 for i in INTERESTS] + [1 if i in has else 0 for i in INTERESTS]
            + [far, far / days, near, 1 if route else 0, min(days, 14) / 14, item['pop'], item['pop'] / days, min(item['hours'] / (8 * days), 2),
               winter and out, winter and warm, summer and out, summer and item['town'] == 'aqaba',
               trip['kids'] and item['hard'], trip['kids'], min(trip['people'], 12) / 12, min(share, 2), share > 1, item['price'] is not None, bool(trip['budget'])]
            + [item['kind'] == k for k in KINDS])
