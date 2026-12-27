# JordanSide AI: research report
Research date: 27 December 2026.

## What was collected
160 places, restaurants and experiences in all 12 governorates and 29 topics on transport and practical matters, from 134 sources.
Files: `ai/datasets/places.json`, `ai/datasets/guides.json`, `ai/datasets/sources.json`, `ai/sources/`.

| Type of source | Read in full | Only the search engine's summary |
|---|---|---|
| Community (Wikivoyage, OpenStreetMap, forums, local groups) | 24 | 8 |
| Official (reserves, ministry, visitor sites) | 2 | 10 |
| Guides and travel media | 0 | 71 |
| Operators | 0 | 9 |
| News | 0 | 8 |
| Data (coordinates, driving times) | 2 | 0 |

**The biggest limit of this dataset:** 106 of the 134 sources were read as a search summary, not as the full page. They are marked `search_summary_only`. Prices and hours from them need a person to open the page or phone the place.

## Method
- Wikivoyage texts were downloaded (CC BY-SA 4.0). Coordinates come from OpenStreetMap, driving times from OSRM without traffic.
- Everything was restated in our own words. No review text was copied. Opinions are kept in their own fields and labelled as opinions in the app.
- A source without a URL is dropped by the build. Seven were dropped.
- Unknown values stay "Not verified". Old prices keep the year in which they were reported.

## Not covered
- Reddit does not allow our search tool, so its threads were not read. Google and TripAdvisor reviews were not copied, because their terms forbid it.
- No interview with a local was made. "What locals say" comes from published texts only.
- Parking was found for no place, opening hours for 9%.
