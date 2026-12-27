# JordanSide AI: architecture

## On the device (works now, also for guests and without internet)
1. **Understanding** (`lib/features/assistant/engine/trip_brief.dart`): rules read days, people, children, month, budget, interests, towns and unwanted towns from Arabic or English, and keep them during the conversation.
2. **Search** (`data/search_model.dart`): a small trained embedding model plus keyword search over the 189 records.
3. **Answer** (`engine/assistant_engine.dart`): texts, facts and warnings come from the records only. There is no text generation, so it cannot invent a price or a place.
4. **Trip**: the existing `TripPlannerEngine` makes the plan. "Continue in the planner" fills the planner with what was said.
5. **Guides**: open trips by approved guides come from the live database through `BookingStore`. The assistant never books.

## Why this design
| Option | First measurement, right record in the top 3 (80 test questions) |
|---|---|
| Keywords only (BM25) | 81.2% |
| Untrained small model | 78.7% |
| Untrained small model + keywords | 87.5% |
| multilingual-e5-small (large) | 87.5% |
| multilingual-e5-small + keywords | 95.0% |
| **Trained small model + keywords (chosen)** | **91.2%** |

e5-small with keywords was better in this first round, but it is far too large to ship in the app. The chosen model is 5.9 MB.

## On the server (written and tested locally, not deployed)
`supabase/functions/travel-chat` lets Gemini word an answer from the same records. The app would send only record ids, and the server reads the facts itself. It requires sign-in, limits length, has daily and per-minute limits, timeouts and a second model, and refuses answers with a number that is in no record, an unknown id, a link or a claimed booking. It needs `ai/server/travel_chat_usage.sql`. The app has no call to it yet.
