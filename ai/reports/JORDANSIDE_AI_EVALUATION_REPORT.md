# JordanSide AI: evaluation report
Run: `flutter test test/assistant_scenarios_test.dart test/assistant_test.dart test/assistant_itineraries_test.dart test/assistant_screen_test.dart`

## Conversations
Each case checks the kind of answer and, where it applies, the days, people, budget, places or fact.

| Set | First try | After fixes |
|---|---|---|
| 144 conversations | 134 (93.1%) | 144 |
| 54 new conversations, written after the first fixes | **46 (85.2%)** | 54 |

**The honest estimate for a sentence the assistant has never seen is about 85%, not 100%.** The code was corrected with these cases in view, so the right column only shows that known mistakes are fixed. All cases were written by us; real visitors were not tested.

Results: `ai/evaluation/results_round1.json`, `results.json`, `results_fresh_round1.json`, `results_fresh.json`.

## Mistakes found and fixed
- "We are a couple" was counted as one person.
- "This weekend" was read as a week.
- "Without Petra" still planned Petra.
- "My budget is 600 JOD" after a plan was taken as a question.
- Some emergency phrases were missed ("we are lost" and Arabic variants).
- A joke request returned places.
- The planner put the Wadi Rum evening in the morning, sights after sunset, and left out the sea when a trip asked for beaches. Fixed in the planner itself.
- "بحر" (sea) was not understood as beaches.
- A month given as a number ("بشهر 10") was ignored. Found in the browser check.
- The Petra Siq was offered as a hidden gem. Found in the browser check.
- Some Arabic word endings were not recognised ("أماكن مش معروفة"), because `\w` does not match Arabic letters.
- Arabic answers contained English prices, seasons and safety notes. All now have Arabic.

## Trips
Nine trips from one message, in both languages: no overlapping visits, no place twice, no day above six hours of driving, no sight after sunset, and from three days on every interest that was named is in the trip. Driving to places outside the town of the day (for example the desert castles from Amman) is part of the visit time, not of the driving total.

## Server code
22 of 22 checks pass against a local stand-in (`ai/server/test_travel_chat.mjs`). **The quality of real Gemini answers was not measured.**

## Not measured
Speed on a real phone, real users, and whether opening hours and prices are still right.
