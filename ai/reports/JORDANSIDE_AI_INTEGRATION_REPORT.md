# JordanSide AI: integration report

## In the app
- New: `lib/features/assistant/` (records, search, engine, screen) and `assets/ai/` (about 6 MB).
- Changed: `lib/features/planner/screens/plan_screen.dart` (a card that opens the assistant, and `PlannerSeed.trip`, which fills the planner) and `pubspec.yaml` (one asset folder).
- Changed: `lib/features/planner/engine/trip_planner_engine.dart`: the desert camp is in the evening, sights end before sunset, and a requested interest is not left out. Plans written by Gemini keep their places as before; only the camp evening moves.
- Entry: Plan tab, "Ask the trip assistant".
- Guests can use it. Messages stay on the device and are not saved.
- The planner's Edge Function `plan-trip` and its limits are unchanged.

## Backend
Nothing was applied to Supabase: no migration, no function, no data.
Ready for the team to review:
1. `ai/server/travel_chat_usage.sql`: one new table and two functions for limits.
2. `supabase/functions/travel-chat/`: the function. It uses the existing `GEMINI_API_KEY` secret.
3. `ai/datasets/knowledge_records.sql`: optional, if records should be edited in the admin dashboard.

After approval: apply 1, deploy 2, try it with a test account, then add the call in the app.

## Privacy
On the device nothing is sent. With `travel-chat`, the question would go to Google. Its free plan may use texts to improve its products, so the app must say so first.
