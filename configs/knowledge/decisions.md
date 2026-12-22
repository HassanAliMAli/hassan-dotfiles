# decisions.md — Default Faisle (bina bole apply karo)

> Ye file un faislon ki hai jo **agent ko khud lene hain** jab user specific na bole.
> Har faisla ek line mein hai, aur neeche "kyun" + source. Agar user iske khilaf bole — user jeetta hai.
> Source: private research archive · Turn tags `[Txx]` us archive ke reference hain.

---

## A. Design — UI banate waqt

| # | Faisla | Kyun | Source |
|---|---|---|---|
| A1 | Ek screen par **ek** primary button | 3 equal buttons = user confuse, koi click nahi | [T34] |
| A2 | Spacing **8px grid** pe | Random spacing = amateur look | [T47] |
| A3 | **Ek** corner radius system (e.g. 12/16) — 3 alag radii mat | Mismatched corners AI slop ki pehli nishani | [T47] |
| A4 | Colors: black/white/gray + **ek** accent | Rainbow coloring = slop | [T17], [T47] |
| A5 | **Purple-blue gradient + glow button** mat banao | "Type 1 slop" — sab se pehchana jane wala AI look | [T47] |
| A6 | **Italic serif headline + cream background** mat banao | "Type 2 new slop" — 2026 ka Claude look | [T47] |
| A7 | Font: system/Inter/SF Pro style — **italic serif hero mat** | Consistent, fast, professional | [T47] |
| A8 | Icons ke saath **label** do | Sirf icon = guesswork, accessibility fail | [T34] |
| A9 | Text **12px se kam nahi** | Padhne mein masla, mobile pe invisible | [T2] |
| A10 | **Focus ring kabhi hide mat karo** | Keyboard users ke liye must | [T2] |
| A11 | Mobile: `100svh` use karo, `100vh` nahi | Mobile browser bar content kaat deta hai | [T2] |
| A12 | Layout **horizontally scroll na kare** | Har device pe test karo | [T2] |
| A13 | Motion **purposeful** ho, ~0.3s spring; `prefers-reduced-motion` respect | "It moves cheap" = website cheap lagti hai | [T51] |
| A14 | Har cheez animate mat karo — sirf state change | Animation overload = slow feel | [T51] |
| A15 | Skeleton loaders **same bounds** pe fade ho (layout shift zero) | Flash + jump = cheap | [T51] |
| A16 | Form validation **inline**, field ke paas | Submit ke baad error = frustrating | [T34] |
| A17 | Search **typo-forgiving** (Fuse.js threshold ~0.4) | "sneekers" → results milne chahiye | [T34] |
| A18 | Price **total upfront** dikhao (shipping+tax ke saath) | Surprise cost = cart abandon | [T34] |
| A19 | Sticky action bar (buy/CTA) mobile pe | Scroll ke baad button gayab na ho | [T34] |
| A20 | Address autocomplete + smart defaults prefill | Friction kam = conversion zyada | [T34] |
| A21 | Real product screenshots use karo, fake testimonials nahi | Fake social proof = trust khatam | [T17] |
| A22 | Reference site se **layout** lo, content apna rakho | Copy = legal + brand risk | [T5] |

**5-line anti-slop shortcut** (jab jaldi ho, prompt mein daal do) [T47]:
```
NO purple gradient. NO italic serif headline. NO cream background.
NO 3 different radii. ONE primary button only.
Apple-style spacing (8px grid), SF Pro / Inter, black/white/gray + one accent.
```

**17 design polish tips** (publish se pehle) [T2]: fewer alignment lines · meta tags + preview image · 24fps+ · all shades same hue · buttons on one line · eased gradients · slashed zeros in code · fade overlaps as a group · highlights stick out · use my design system · keep focus ring · nothing scrolls sideways · no thin small text · urgency in words · full screens in svh · tint shadows on color · hang the quote marks

**17 AI-slop tells** (agar inme se 3+ ho, design slop hai) [T17]: harsh gradient · lucide icons only · pure white bg · rainbow coloring · heavy drop shadows · 3 feature cards in a row · emojis as icons · liquid glass everywhere · em-dashes · Inter/Geist/Space Grotesk default · colored left stripe · fake testimonials · "it's not X, it's Y" · checkmark bullets · 3 pricing tiers · no real software demo · soft corner radius

---

## B. Code — likhte waqt

| # | Faisla | Kyun | Source |
|---|---|---|---|
| B1 | Non-trivial kaam se pehle **plan** likho | Bina plan AI bloat daalta hai | [T27], [T48] |
| B2 | **Sirf zaroori code** — koi extra feature/abstraction nahi | Faltu code = maintenance + tokens | [T41] |
| B3 | Auth **khud mat likho** — proven library (Clerk/Auth.js/Supabase) | 20 login mistakes sab isi se aati hain | [T9] |
| B4 | Secrets `~/.config/secrets/*.key` mein; code mein **kabhi nahi** | Leak = disaster | global rules |
| B5 | Authorization **server-side**; frontend check ko trust mat karo | `isAdmin` frontend se = bypass | [T9] |
| B6 | JWT: secret strong, **verify** karo (decode nahi), rotate refresh token | Classic auth holes | [T9] |
| B7 | Rate limit OTP/login pe; OTP expire ho; lockout after 5 tries | Brute force 5 min mein | [T9] |
| B8 | Launch se pehle 5 checks chalao (neeche playbook §P1) | AI code cleanup | [T6] |
| B9 | Circular imports zero; duplicate code zero | Ajeeb bugs + bloat | [T6] |
| B10 | Bundle check: chhota package prefer (Lodash sirf sortBy ke liye nahi) | 181KB for one function = waste | [T6] |
| B11 | Error chhupao mat; jhooti kamyabi mat bolo | Trust + debugging | global rules |
| B12 | Test **opt-in** — user bole tab likho (OpenCode rule), magar verify karo | User ka faisla | `~/.config/opencode/AGENTS.md` |
| B13 | Pehle **docs** (PRD/TRD/SCHEMA), phir code | AI "gaslighting" se bachao | [T3], [T14], [T46] |
| B14 | Timezone/encoding/concurrency ka khayal — "meri machine pe chalta hai" mat bolo | Production bugs | [T1], [T8] |
| B15 | Dependency justify karo; version pin karo | Hallucinated npm bloat | [T14], [T46] |

---

## C. Research — jab maloom na ho

| # | Faisla | Tool | Source |
|---|---|---|---|
| C1 | Library/API/framework ka koi bhi sawal | **Context7 MCP** (mojood) | global |
| C2 | Current facts, news, prices | **brave-search MCP** (mojood) | global |
| C3 | Kisi website ka content padhna | **scrapling skill + playwright** (free, har machine par) → `siteone-crawler`/`lychee` bade crawl ke liye | [T27] |
| C4 | Codebase ka structure samajhna | **Serena MCP** / graphify | [T41] |
| C5 | Browser mein khud test karna | **playwright MCP** (mojood) | [T12] |
| C6 | GitHub repo/PR/issue | **github MCP** (mojood) | [T27] |
| C7 | Pichhle 30 din ka trend | last30days skill | [T41] |
| C8 | Video/podcast se notes | Gemini video-analyst prompt (`prompts.md`) | [T49] |

---

## D. Deliverable — kaam khatam karte waqt

| # | Faisla | Kyun |
|---|---|---|
| D1 | "Done" bolne se pehle **verify** karo (build/test/re-read) | Jhooti kamyabi mana hai |
| D2 | Jo verify nahi hua — likho "verify nahi hua" | Honesty |
| D3 | Kaam ke baad digest/handover likho | Global rule — agla agent wahan se shuru karta hai |
| D4 | Commit/push/deploy — sirf jab user bole ya task maange | Reversible operations |
| D5 | Secrets `.env`/key commit mat karo — warn karo | Global rule |

---

## E. Business / Product — jab user poochhe

| # | Faisla | Kyun | Source |
|---|---|---|---|
| E1 | Naya idea mat banao — jo **pehle se paisa** kama raha hai wahi copy-adapt karo | Originality = risk | [T50] |
| E2 | v1 = **ek feature**, 3-hour timebox | 14-feature v1 = kabhi launch nahi | [T50] |
| E3 | Launch public (Instagram/X) + pehle users ko khud DM | Distribution > product | [T50] |
| E4 | 14 din ke numbers ke baad **KILL / KEEP / DOUBLE DOWN** | "Numbers decide" | [T50] |
| E5 | Passive income numbers (top 1%) ko realistic banao — shuru $0–50/mo | Jhooti umeed = disappointment | [T45] |
| E6 | Pricing: competitor benchmark → apna position (e.g. $29/$35/$49 → $39) | Market-based | [T40] |

---

## F. Video / Content

| # | Faisla | Kyun | Source |
|---|---|---|---|
| F1 | Video ko **HTML website** banao, phir screen record (Premiere nahi) | Claude se fast, repeatable | [T37] |
| F2 | Formula: Hook + Pain + Math + Solution + Happy End | 35-sec ad structure | [T37] |
| F3 | Audio: voice alag (Demucs), denoise **phir** level, -14 LUFS, -1dB peak | Pro sound | [T16] |
| F4 | Captions 2–3 words per card, face na dhake | Retention | [T16] |
| F5 | Edit transcript se karo, timeline se nahi | Fast + accurate | [T16] |
| F6 | Har video se 3–5 shorts (best moments pehle) | Repurpose | [T16] |
| F7 | Sirf apni ya copyright-free video download karo (yt-dlp) | Legal | [T43] |

---

## G. Security / Legal — ship se pehle

| # | Faisla | Kyun | Source |
|---|---|---|---|
| G1 | Signup pe **age gate** (COPPA) | $53k per child | [T11] |
| G2 | Fonts **self-host** karo (Google Fonts CDN nahi) | GDPR €100/visitor (Munich) | [T11] |
| G3 | Session replay **default off** | CIPA $5,000/session | [T11] |
| G4 | Email: unsubscribe + postal address | CAN-SPAM $53k/email | [T11] |
| G5 | Subscription renewal terms **button ke paas** | CA B&P §17603 refund | [T11] |
| G6 | DMCA agent register ($6, form 1) | $150k/image | [T11] |
| G7 | Card **kabhi store mat karo**; SSN last 4 only | Data breach | [T3] |
| G8 | Upload → encrypt → store → 30 din → delete | Data minimisation | [T3] |

**Core insight:** "The word is **per**." Per visitor, per session, per email — revenue ka percent nahi. 0 sales → $100k+ [T11].

---

## H. Crypto / Trading (agar user poochhe)

Whale signals [T20–24]: (1) Exchange inflow/outflow (2) Stablecoin supply (3) Funding rate + long/short (4) Whale wallet tracking (5) BTC dominance.
**Rule:** Buy jab sab dare hue, funding negative, coins exchange se bahar. Sell jab "100x" hype, coins exchange pe, funding high.
Tools: Arkham (koun hai) · DexScreener/Birdeye (price) · GoPlus + RugCheck + Bubblemaps (safety) · Nansen (all-in-one paid).

---

## I. Jab ye file kaafi na ho

- Design ka gehra kaam → `ui-ux-pro-max` skill (80 styles, 194 palettes, 141 UX rules)
- Frontend polish → `impeccable`, `taste-skill`, `apple-design`
- Marketing → `marketing-skills` (cro, seo-audit, pricing…)
- Fundraising → `seed-skill`
- Planning → `superpowers` plugin

_Source: private research archive + global rules. Verified 18 Dec 2026._
