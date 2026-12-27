# JordanSide AI: dataset report
Rebuild: `node ai/scripts/build_dataset.mjs`. Check: `node ai/scripts/validate_dataset.mjs` (result in `dataset_quality.json`: 0 errors, 0 warnings).

| File | Content |
|---|---|
| `ai/datasets/places.json`, `places.csv` | 160 records with all fields |
| `ai/datasets/guides.json`, `transport.json` | 29 topics, driving table |
| `ai/datasets/community_recommendations.json` | 77 places with traveller opinions |
| `ai/datasets/sources.json` | 134 sources with URL, type and licence |
| `ai/datasets/itinerary_examples.json` | 9 trips made by the app's planner from one message |
| `ai/datasets/knowledge_records.sql` | Database-ready records. Not applied |
| `ai/images/images.json` | 87 photos with author, licence and page |
| `ai/training/seed_queries.jsonl` | 858 training questions, 440 Arabic and 418 English |
| `ai/evaluation/` | Test questions, conversations and results |

## Quality
Confidence: 15 high, 128 medium, 17 low. 55 records rest on one source.

| Field | Filled |
|---|---|
| Position | 74% |
| Photo | 54% |
| Access | 47% |
| Entry fee | 41% |
| Budget level | 29% |
| Best time of day | 13% |
| Address | 14% |
| Opening hours | 9% |
| Transport to the place | 3% |
| Parking | 0% |

An empty field is shown as "Not verified". 65 photos were in the planner already; 22 were added after looking at each candidate. 73 records have no photo: no clear openly licensed one was found, or Wikimedia's search refused the request (it was overloaded).

The records are mostly in Amman (41), Aqaba (30) and Ma'an (18). Mafraq (2) and Zarqa (4) are thin.
The training questions were written for this project. They are not real user questions.
