# JordanSide — Competition demo plan (draft)

**Total: 6–7 minutes.** Run in demo mode. Every DEMO item is visibly labelled. Say so out loud.

1. **The problem (30 s).**
   - Tourists juggle guides, maps and planning across many apps.
   - Local guides and hosts depend on agencies or social media, where unlicensed organizers are a known problem (JSTA warning).
2. **Local-first Home (45 s).**
   - The local trips strip.
   - Open the Figma V4 prototype to show the verified-organizer badge and "what verified means".
3. **Plan tab (2 min).** Questionnaire: 4 days, history + food, nut allergy, a child aged 8.
   - Show the plan: real catalogue places, sourced restaurants, JETT fare labelled "reported", taxi "estimate".
   - Show the excluded DEMO cooking experience (allergy), and explain that this is a hard rule.
   - Open the compare sheet. Say: "commission never affects ranking", and show the test that proves it.
4. **Evaluation (45 s).**
   - Run `flutter test test/planner_engine_test.dart`.
   - Show 98 engine cases with hard constraints passing, plus the soft-expectation score.
   - Say clearly: the engine is rule-based; the LLM layer is the next step.
5. **Digital Passport + offline missions (1 min).** Already-built strengths: provisional → official stamp, private photos.
6. **Provider & admin (45 s).**
   - Figma flow 4: guide uploads licence → admin checklist → approval → badge.
7. **Roadmap & honesty (30 s).**
   - What is real, what is demo, what is blocked on the backend.

**Before the demo:**
- The backend contract and at least one real approved provider, if possible.
- Otherwise, present the marketplace as a prototype.
