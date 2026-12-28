"""SIMULATED answers, only to check that learning from answers works at all:

    python simulate.py price  answers.jsonl    people who care far more about the price than the model believes
    python simulate.py random answers.jsonl    people who tap anything

then  SUGGESTION_OUT=<folder> python train.py answers.jsonl
The first must be accepted by the gate and the second refused. Nobody gave
these answers, and the results say nothing about real travellers.
"""
import json, math, random, sys

mode, path = sys.argv[1:3]
import generate as g  # also writes the generated choices again, always the same

random.seed(77)
with open(path, 'w') as f:
    for person in range(400):
        for _ in range(8):
            t, offers = g.traveller(), [g.offer() for _ in range(4)]
            t['budget'] = t['budget'] or t['days'] * t['people'] * 28
            def value(o):
                return 0 if mode == 'random' else .2 * g.worth(t, o) - .25 * (o['price'] if o['price'] is not None else 25)
            v = [value(o) - math.log(-math.log(random.random())) for o in offers]
            liked = random.random() < .7
            f.write(json.dumps({'simulated': True, 'person': person, 'trip': t, 'offers': offers, 'chosen': v.index(max(v) if liked else min(v)), 'liked': liked, 'why': None, 'test': False}) + '\n')
