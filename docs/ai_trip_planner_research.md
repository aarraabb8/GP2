# JordanSide — AI Trip Planner: approach and evaluation (2026-12-01)

Status: **research and design only. Not implemented, and no paid API has been subscribed.**

## Recommendation
Use **tool-calling + structured app data + light retrieval (RAG)**. Do **not** fine-tune.

Why:
- The facts the planner must get right already live in typed Dart catalogs: places and stamps (`PassportCatalog`), restaurants with sources (`RestaurantCatalog`), and fare estimates (`TransportEstimator`). The model should *call* these rather than memorise them. That way, answers can't invent prices, names or opening hours.
- Fine-tuning needs a labelled dataset that we don't have. It bakes in facts that go stale, and it costs money and time per retrain. It also doesn't stop hallucination about data outside the training set.
- RAG covers the long-tail text (place descriptions, safety notes, the research docs). Tools cover anything that must be exact.

## Architecture
1. **Client (Flutter)** sends the user request plus their profile (language, days, budget, interests, collected stamps).
2. A **server function** (Supabase Edge Function, pending team approval) holds the LLM API key. The key never ships in the app.
3. The model receives a system prompt with hard rules:
   - use only IDs returned by tools
   - label estimates
   - never invent people, prices or hours
   - reply in the user's language
4. **Tools:**
   - `search_places(region, theme)`
   - `list_restaurants(town, vegetarian)`
   - `estimate_transport(from, to, night)`
   - `passport_progress()`
5. The output is **structured JSON**: days[] → stops[] (each with a catalog ID), transport legs with their estimate basis, and warnings.
6. **Server-side validation:** reject any ID that isn't in the catalog, and any price that didn't come from a tool. Then render natively with the existing Trips UI (`TripPlanStore`).
7. **Fallback:** if the API is unavailable, use the deterministic rule-based planner (template itineraries by region).

## Model choice
The design is provider-agnostic. Any current model with reliable tool-calling and JSON output from a major provider works. Pick one by:
- Arabic quality on the evaluation set
- tool-call accuracy
- cost per plan
- latency

Check the providers' official pricing pages at decision time. Prices are not quoted here because they change.

## Data
- **Have:**
  - 21 passport stamps across 8 regions
  - 22 sourced restaurants
  - fare estimates with sources
- **Need (with team approval):**
  - verified coordinates
  - opening seasons
  - accessibility notes
  - real guide and provider records via a licence-verification flow (MoTA licence, JTGA)
- **Not to use:**
  - scraped reviews or menus
  - invented guide profiles

## Evaluation
`docs/ai_planner_eval_set.json` has 15 bilingual cases (EN/AR). They cover:
- heritage, family and multi-region plans
- vegetarian food
- unknown towns (must admit there's no data)
- price traps (menu prices aren't verified)
- guide booking (demo only)
- delivery (not offered)
- night taxi estimates
- passport challenges
- safety

**Metrics:**
- % of plans with only valid catalog IDs (target 100%)
- % with zero invented prices or names (target 100%)
- language match
- human rating of the itinerary's sense (1–5)
- latency and cost per plan
