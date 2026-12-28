# Suggestion model

Orders places, guide trips, activities and home cooking for one traveller, by
days, month, group size, children, budget, interests and route. It is a small
network (16 hidden units, 18 KB) that runs on the phone. It writes no text and
decides no rules: places left, ages, dates, closed months and "costs more than
the whole budget" are checked in code (`Suggestions.possible`, `Eligibility`).

## Data

| What | How much | What it can teach |
|---|---|---|
| Real trips to Jordan, from public Flickr positions and iNaturalist observations | 1,375 trips, 1,133 people | which places go together, in how many days and which month |
| GENERATED choices (`generate.py`) | 20,000 | money, group size, children |

The real trips hold a random group number, days, month and places. No name,
account, year, date or position. They stay on the project PC because this
repository is public; `data/real_trips_summary.json` has the totals.

The generated choices were made by a program from assumptions written in
`generate.py` (usual prices, how much people mind a price). Nobody made them.

## Results (`results.json`)

Travellers are split 70/15/15, nobody in two parts. The settings were chosen on
the validation part. An earlier model on part of the data had been tested the
same way before, with another split.

Test part, 1,362 questions from 231 real trips: some places of a real trip are hidden and
89 places are put in order.

| | Model | Most visited first | Planner rule until now |
|---|---|---|---|
| Some places of the trip known: hidden ones found in the first 10 | **71%** | 44% | 26% |
| Some places known: one right in the first 3 | **61%** | 36% | 19% |
| Only days and month known: found in the first 10 | 41% | 41% | 22% |

- Gain in NDCG@10 over most visited: +0.141 (95% range 0.108 to 0.172); over the old rule: +0.305 (0.272 to 0.340).
- **With nothing known about the traveller it is not better than "most visited first".** It helps once there are towns or interests.
- Inside one town (`within_town.py`) the first 3 hold 69% of the visited places, the old rule 53%. "Most visited" gets 71%, so there the gain is mostly from knowing which places are popular. The planner adds weight for a stated interest, which costs 2 points here and keeps the wishes in the plan (65% of stops match one, 69% with the old rule).
- Generated choices: right one of 8 in 39% (chance 12.5%, about 39% is the most possible). This only says that it learned the assumptions.

## Limits

- Photo trips show only what was photographed, by people who post pictures. Restaurants, prices and group size are not in them.
- **How it handles budget and group size has not been checked on real people.** Only real answers can do that.
- Interests in the real trips are worked out from the places, not said by the traveller.

## Learning from answers

1. On the phone (`taste.dart`): a thumb up or down and its reason move a few weights for this person at once. "Forget everything" clears them.
2. For everyone: only after a yes, and only for signed-in people, the answer goes to `suggestion_answers` (`ai/server/suggestion_answers.sql`, a **proposal that is not applied**). Until then answers wait on the phone.
3. An admin exports the answers, then `python ai/suggestions/train.py answers.jsonl`. Test accounts are left out. The new model replaces the old one only if it passes `gate()`, and reaches people with an app update. Nothing retrains by itself.

Checked with SIMULATED answers (`simulate.py`, 3,200 from 400 made-up people):
people who care much more about price than assumed took the right-choice rate
from 53% to 75% and the new model was accepted; people who tap at random gave
40% against 39% and it was refused.

## Run it again

```
python collect_flickr.py          # in a data folder with fg.json, the file list of the dataset
python collect_inaturalist.py
python ai/suggestions/build_trips.py <data folder>
python ai/suggestions/generate.py
python ai/suggestions/train.py
flutter test test/suggestion_model_test.dart test/planner_model_test.dart
```

`features.py` and `suggestion_model.dart` must compute the same numbers;
`test/fixtures/suggestion_parity.json` checks it.

## Sources

- [Flickr-Geo](https://huggingface.co/datasets/do-me/Flickr-Geo), ODC-BY. Only position, day and account were read, no photo.
- [iNaturalist](https://www.inaturalist.org) observations in Jordan through its public API. Only position, day and account were read.
