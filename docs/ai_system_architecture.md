# JordanSide AI Trip Planner — System architecture (Phase 1 proposal)

Status: **design only. Nothing is trained, deployed or subscribed.** The current in-app "AI planner" is a template generator (`lib/features/ai_planner/models/planner_request.dart`) and must not be presented as AI until this system exists.

## 1. What the planner must do

The planner turns a tourist's needs into a feasible, day-by-day plan that:
- uses only real catalogue records and real marketplace listings
- respects hard constraints: dates, budget ceiling, allergies, mobility, maximum driving time
- shows bookable local trips **when they genuinely fit**, and compares them honestly with doing it independently
- explains its choices in Arabic or English

## 2. Options compared

| Option | What it is | Strengths | Weaknesses for JordanSide | Verdict |
|---|---|---|---|---|
| 1. LLM + tool calling | The model calls functions (`search_listings`, `search_places`, `estimate_leg`) and writes the plan | Good language understanding; grounded if tools are the only data source | Weak at arithmetic, scheduling and hard constraints; output can still be infeasible | **Use for understanding and explanation** |
| 2. RAG | The model retrieves text passages (descriptions, tips) | Long-tail knowledge, citations | Doesn't solve scheduling or availability | **Use narrowly**: place descriptions, tips, safety notes |
| 3. Recommendation engine | Scores and ranks candidates for a user profile | Deterministic, explainable, testable, cheap | Needs features and data; no language | **Use for candidate ranking** |
| 4. Hybrid planning engine | Rank → constraint check → optimizer → LLM explains | Correct by construction; auditable; matches your preference | More components to build | **Recommended** |
| 5. Fine-tuning an open model | Train weights on itinerary examples | Style / format consistency | No labelled data; facts go stale; doesn't enforce constraints; GPU cost; can still invent places | **Not justified now.** Revisit only for Arabic style once we have hundreds of reviewed plans |

**Decision:** hybrid (4). The LLM is used for parsing and explanation only. Choosing, scheduling and pricing are code.

## 3. Pipeline

```mermaid
flowchart TB
  Q[Questionnaire + free text] --> PARSE[LLM: parse to TripRequest JSON<br/>validated by schema]
  PARSE --> CAND[Candidate retrieval<br/>SQL filters: region, dates, open, age, accessibility, allergy exclusions]
  CAND --> RANK[Ranker: relevance score<br/>interests · budget fit · distance · season · quality signals]
  RANK --> MATCH[Marketplace matcher<br/>listings with seats on dates, within budget]
  RANK --> OPT[Itinerary optimizer<br/>day clustering by region + ordering + time windows]
  MATCH --> OPT
  OPT --> CHECK[Constraint checker<br/>no overlap · opening hours · drive time · budget · allergies]
  CHECK -->|fail| OPT
  CHECK --> EXPLAIN[LLM: explain in user language<br/>may only cite IDs it was given]
  EXPLAIN --> VALID[Output validator<br/>every ID exists · every price came from data]
  VALID --> UI[Plan screen + Compare card]
```

**Where each part runs:**
- The LLM calls run on the **server only**. The key never ships in the app.
- Ranker, optimizer and checker are plain code: Dart (testable in Flutter tests) or server code. Which one depends on Khaled's backend decision.

## 4. Questionnaire (progressive)

**Step 1 — essential, about 30 seconds:**
- dates (or number of days)
- arrival city
- party: adults, children with ages
- interests (multi-select chips)
- budget: total or per person, with currency

**Step 2 — revealed by answers, all skippable:**

| Section | Questions | Shown when |
|---|---|---|
| Stay | Where you stay, or "decide for me" | Always |
| Food & safety | Allergies (hard), diet (vegetarian / vegan / halal), dislikes, "traditional food?" | Always; allergies flagged as private |
| Mobility | Walking limits, accessibility needs | Always, one toggle that expands |
| Kids | Activity suitability | Children > 0 |
| Transport | Rental car / driver / public / taxi / ride-hailing | Always |
| Style & pace | Relaxed–busy, private vs group, luxury–budget, authentic local | Always |
| Day shape | Wake-up time, max driving per day, activities per day, free time | "Fine-tune" link |

## 5. Marketplace matching and ranking integrity

**Eligibility filters — a listing is considered only if all are true:**
- the provider is verified for the listing's category
- the listing is published
- it has a session within the trip dates with enough seats for the party
- the price per person × party ≤ remaining budget × tolerance (1.1)
- its age / accessibility rules are compatible
- its allergy declaration is compatible
- its region is reachable within the day's maximum drive

**Relevance score** (same formula for listings and independent places):

```
score = 0.40·interest_match + 0.20·budget_fit + 0.15·logistics_fit (distance/time)
      + 0.10·schedule_fit + 0.10·quality (verified reviews, completion rate; neutral if none)
      + 0.05·novelty (hidden-gem / less-visited bonus if user asked)
```

**Integrity rules — enforced in code and tested:**
1. **Commission, promotion and price paid to JordanSide are not inputs to the score.** The ranker doesn't receive these fields.
2. A listing is shown as "fits your plan" only if its score ≥ the best independent alternative for the same slot − ε. Otherwise the independent plan stays the default.
3. Sponsored placements, if ever introduced, appear in a separate labelled "Sponsored" row, never inside the AI plan.
4. When nothing fits: "No bookable local trip matched your dates and budget — your plan is fully independent. We'll keep looking." Plus "Notify me".

**Compare card (Option A vs Option B):**

| | A · Local trip | B · Independent |
|---|---|---|
| Who | Organizer, badge | You |
| Includes | Inclusions | Your stops |
| Price | Real price per person | Estimate range, labelled |
| Seats / dates | Live | Flexible |
| Why it fits | Top 3 matched factors | — |
| Trade-off | Fixed schedule | You arrange transport |

## 6. Plan output (schema sketch)

```json
{
  "plan_id": "…", "request_hash": "…", "lang": "ar",
  "days": [{
    "date": "2027-03-14", "start": {"place_id": "town:amman"},
    "items": [
      {"kind": "listing", "listing_id": "L-123", "session_id": "S-9", "start": "08:00", "end": "17:00",
       "price": {"amount": 45, "currency": "JOD", "basis": "listing"}},
      {"kind": "place", "place_id": "P-roman-theatre", "start": "18:00", "duration_min": 60,
       "fee": {"basis": "unknown"}},
      {"kind": "leg", "from": "town:amman", "to": "town:wadi_musa", "mode": "jett",
       "km_est": 242, "cost": {"min": 10, "max": 10, "basis": "published_fare"}}
    ],
    "meals": [{"slot": "lunch", "place_id": "R-sufra", "note": "allergen info not verified"}],
    "budget": {"est_min": 60, "est_max": 85}, "warnings": ["…"], "sources": ["…"]
  }],
  "local_trip_matches": [{"listing_id": "L-123", "score": 0.82, "why": ["dates","desert","budget"]}],
  "unverified": ["opening hours for P-…"]
}
```

## 7. Constraint checks (each one is a unit test)

- Dates are within the arrival and departure window.
- No time overlap; travel time is inserted between items.
- Opening hours are respected where they are **verified**; otherwise a warning is shown.
- Daily drive time ≤ the user's maximum.
- Budget: the sum of the minimum estimates ≤ budget, or the over-budget amount is shown.
- Allergy-incompatible listings are excluded; restaurants carry the "confirm" note.
- Every `*_id` exists in the database; every price has a `basis`.

## 8. "Training" — what is real

| Component | Learns from data? | When |
|---|---|---|
| Parser / explainer | No training; a hosted LLM with a schema + few-shot prompts | Phase 3 |
| Ranker | Phase 3: hand-weighted, interpretable. Later: learning-to-rank (e.g. gradient-boosted trees) trained on **real** logs (impressions → clicks → bookings) once there are enough | Only after real usage data. We will not report a trained model before then |
| Embeddings (optional) | Pretrained multilingual embedding model for "similar places" and free-text interest matching | Phase 3 if evaluation shows a gain |

For the competition, the honest and impressive story is: *"a constraint-satisfying hybrid planner with a measurable evaluation, and a defined path to learning-to-rank from real bookings."*

## 9. Edge cases

| Case | Behaviour |
|---|---|
| A matched trip fills up between plan and booking | The booking fails cleanly (server capacity check); the plan offers the next session or reverts to independent |
| The organizer changes the price | The plan shows the old and new price; re-confirmation needed |
| The trip is cancelled by the organizer | Notification; the plan slot becomes "needs replacement" with suggestions |
| The user changes dates | Bookable items outside the new dates are flagged; nothing is auto-cancelled |
| Unknown destination / no data | "We don't have verified information for X yet." No invention |
| Impossible schedule (e.g. Petra + Aqaba + Jerash in 1 day) | The checker fails; explains and offers to split across days |
| Insufficient budget | Shows the minimum feasible cost and what to drop |
| Prompt injection in free text or listing descriptions | Listing text is passed as data; the LLM can't call booking tools; the output validator rejects unknown IDs |

## 10. Evaluation

The current 15 cases (`docs/ai_planner_eval_set.json`) become ≥ 100 in Phase 3:
- normal, family, budget, allergy
- AR / EN / mixed
- unknown places, conflicts, impossible schedules
- requests for fabricated services

**Automatic metrics:**
- ID validity (100%)
- invented prices (0)
- constraint pass rate
- budget error
- language match
- latency, cost per plan

**Human metrics:**
- relevance (1–5)
- Arabic quality (1–5)

The run is repeatable via a script that stores results per commit.
