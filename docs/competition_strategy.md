# JordanSide — Competition strategy & business model (Phase 1)

## 1. Positioning

**"Discover Jordan through the people who know it best."**

JordanSide is a **local-to-tourist marketplace**:
- verified locals publish trips and experiences
- tourists book them

It is supported by:
- an AI planner that **matches plans to real local trips**
- an honest place catalogue
- offline travel tools
- a Digital Passport

## 2. Competition-readiness assessment

| Question | Honest answer today | What makes it true by the final demo |
|---|---|---|
| What makes it different? | On paper: local-first + AI matching + passport. In code: only the passport/missions are real | Working marketplace loop: provider publishes → admin verifies → tourist's AI plan surfaces it → booking with capacity check |
| What problem does it solve better? | Tourists in Jordan use separate tools for guides, planning and maps; locals depend on agencies or social media (the JSTA warns about unlicensed organizers on social media) | Verified-provider badges with an explanation + one plan that mixes booked and independent stops |
| What can be demonstrated live? | Passport progression, missions (offline + provisional stamp), restaurant catalogue, fare estimator | Add: plan → compare → book → admin approval → guide sees the booking |
| What is technically impressive? | Offline-first missions with server-side verification; RTL bilingual design system | Add: constraint-checking hybrid planner with an evaluation report; atomic seat booking; role-based apps + web admin |
| What evidence supports claims? | Tests (about 130 cases), sources on every restaurant and fare | Add: AI eval results (≥ 100 cases), demo of the overbooking test, audit log |
| Highest judging impact | 1) AI → local trip match, 2) verification flow end-to-end, 3) offline missions, 4) polished bilingual UI | — |
| Must be finished before the demo | Backend contract with Khaled; marketplace tables; admin verification; Plan v1 | See `implementation_roadmap` (after approval) |

**Claims we will not make:**
- "trained AI model" (until something is actually trained)
- "verified guides" (unless admin really checked)
- any user numbers or revenue

## 3. Monetization options

| Model | How it earns | Fit for tourists (occasional visitors) | Fit for locals | Risk |
|---|---|---|---|---|
| A. Free preview + one-time premium plan | Pay once for the detailed plan | OK; one-off purchase matches one trip | Neutral | Paywall reduces adoption; small revenue |
| **B. Free AI + booking commission** | % of completed marketplace bookings | Best: no cost to plan | Pay only when they earn | Revenue depends on inventory and conversion |
| C. Free allowance + credit packs | Pay for heavy AI use | OK | Neutral | Complex to explain |
| Subscription | Monthly fee | **Poor**: tourists visit rarely | — | Rejected, per your brief |

**Recommendation:** B as the core. Optionally A's "premium plan" later (e.g. PDF / offline pack with extra customization) as a one-time purchase, never required.

**Other revenue:**
- clearly labelled promoted listings, **outside** AI ranking
- optional provider tools later

**Provider fairness:**
- no listing fee
- commission only on completed bookings
- transparent statement per booking
- cancellation rules shown to both sides before booking

## 4. Unit economics: illustrative only, every input is an assumption

These are **not** market data. They show the structure and which numbers to look up. Payment fees must come from the chosen provider's contract (PayTabs, HyperPay and Amazon Payment Services operate in Jordan).

**Assumptions:**

| Input | Assumed value | Why |
|---|---|---|
| Average booking value | 80 JOD (2 people × 40) | Placeholder |
| Commission | 12% | Placeholder; to be agreed with providers |
| Payment processing | 2.9% + 0.20 JOD, paid by the platform | Placeholder; replace with the contract rate |
| AI cost per plan | 0.03 JOD | Placeholder; depends on model and tokens |
| Plan → booking conversion | 3% | Placeholder; to be measured |
| Bookings refunded in full | 8% | Placeholder |
| Fixed hosting / month | 50 JOD | Placeholder |

**Per completed booking:**

| Item | Value |
|---|---|
| Commission | 80 × 12% = **9.60 JOD** |
| Payment fee | 80 × 2.9% + 0.20 = **2.52 JOD** |
| AI cost attributed | 0.03 / 3% = **1.00 JOD** |
| Net before refunds | **6.08 JOD** |
| Net after 8% full refunds (fee lost on refunded) | **5.39 JOD** |

**Break-even** = 50 / 5.39 ≈ **9.3 bookings per month.**

**Sensitivity to commission** (other assumptions unchanged):

| Commission | Net after refunds per booking | Break-even bookings / month |
|---|---|---|
| 8% | 2.45 JOD | 20.4 |
| 10% | 3.92 JOD | 12.8 |
| 12% | 5.39 JOD | 9.3 |
| 15% | 7.60 JOD | 6.6 |

The model is very sensitive to **payment fees and AI cost per booking**. That's why AI is free but cheap per plan (small model for parsing, code for planning).

## 5. What to measure (events defined, no numbers until real)

- `plan_created`
- `local_matches_found` (count; 0 counts as "independent")
- `match_impression`, `match_click`
- `listing_view`
- `booking_started`, `booking_confirmed`, `booking_cancelled`, `refund_issued`
- `review_submitted`

**Derived:**
- conversion per plan
- % of plans with no match
- net commission per completed booking
- cancellation rate
- tourist and provider satisfaction (in-app 1–5 survey)

## 6. Sources

- Airbnb — rules for Experience hosts in Jordan (guide licence; home-food licence)
- Jordan Times — JSTA warning on unlicensed tour organisers
- FAOLEX — Law No. 9 of 2024 amending the Tourism Law
- Jordan Times — Best payment gateways in Jordan; PayTabs Jordan page
