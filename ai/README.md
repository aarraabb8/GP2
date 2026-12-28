# JordanSide AI
Knowledge base, search model and evaluation of the trip assistant (`lib/features/assistant`).

| Folder | Content |
|---|---|
| `datasets/src` | Edited by hand. Everything else in `datasets` is generated |
| `scripts` | Build, validate, find photos |
| `training` | Search model |
| `evaluation` | Questions, conversations, results |
| `server` | Proposal and tests for the server part |
| `reports` | Seven reports. Start with `JORDANSIDE_AI_REMAINING_TASKS.md` |

After a change in `datasets/src`: run `node ai/scripts/build_dataset.mjs`, `node ai/scripts/validate_dataset.mjs`, retrain (`training/README.md`), then `flutter test`.

`suggestions/` holds the model that orders places, trips, activities and food by days, group and budget: see [its README](suggestions/README.md).

Texts from Wikivoyage are CC BY-SA 4.0, map data is © OpenStreetMap contributors (ODbL).
