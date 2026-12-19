# prompts.md — Ready Prompts

> Ye prompts copy-paste ke liye hain. Jahan prompt chhota hai wahan poora text yahan hai;
> jahan lamba hai wahan `important_breakdown.md` ka Turn number diya hai (wahan verbatim hai).
> `[Txx]` = Turn.

---

## 1. Token bachane ka prompt (limit ke waqt) [T10]

```
10% left. Talk less.
Every word you write, I pay for.
No intro. No summary. No "You're absolutely right!"
Don't explain the code. Just write it.
One file. Not five.
Don't read the whole codebase again. You read it an hour ago.
Don't apologize. Apologies cost tokens.
If you hit the limit mid-sentence, pick up exactly there after the reset.
No bold. No bullet points. Just words.
Don't make me regret this.
```

---

## 2. Anti-slop design shortcut [T47]

```
Build this UI with Apple-level restraint:
- NO purple gradient, NO glow buttons
- NO italic serif headline, NO cream background
- NO 3 different corner radii — pick one system
- ONE primary button per screen, everything else secondary/ghost
- Spacing on an 8px grid, generous white space
- Font: SF Pro / Inter style, one family
- Colors: black / white / gray + ONE accent
- Motion: subtle spring, ~0.3s, respect prefers-reduced-motion
- Real product screenshot, not a fake illustration
```

---

## 3. Apple-design review prompt [T47]

```
Review this page against Apple's 17 design principles:
spacing (8px grid), typography hierarchy, colour restraint (b/w/gray + 1 accent),
consistent corner radius, one primary action, alignment, real screenshots,
subtle motion (~0.3s).

List every violation as: issue → why it looks AI-made → the fix.
Then rebuild the page with the fixes applied.
```

---

## 4. Dashboard master prompt — Talmo [T26]

Poora verbatim: `important_breakdown.md` line ~401.

```
Build a premium dark-mode SaaS dashboard "Talmo" — Architecture Studio Management App.
Branding: app name Talmo, subtitle "Holden + Moor". Navbar: logo left; tabs Studio,
Planner, Calendar, Tasks, Projects, Team, Reports; right: search (⌘K), bell with dot,
avatar "NP", black "+ New". Font Inter. Background #0A0A0A, cards #141414 with 1px
border #262626, radius 16px. Accents: lime #D4FF4F, orange #FF6B2C, blue #4F7CFF.
Page 1 — Planner (default): title + subtitle, date pills, filters (Everyone,
Architecture, Interiors, Landscape), Timeline/Agenda toggle, "Export week".
Weekly grid 08:00–19:00 with 7 people rows and task bars. Right sidebar "Tue in numbers".
Bottom toast with Undo.
Page 2 — Reports: KPIs 2,841h / £227,573, line+bar charts (Recharts), fee burn by project.
Page 3 — Studio: summary cards.
Tech: React + Tailwind + Recharts + Framer Motion, dark only, dummy data,
animated number count-up.
Pro tip: exact layout — left timeline grid, right stats sidebar, Reports with 4 KPI
cards on top and 2 charts below.
```

---

## 5. Dashboard master prompt — High4Tech fintech [T28]

```
Build a premium AI-first fintech dashboard, light mode.
Background #FDFCF8 off-white with soft pastel gradient blobs right.
Centered card radius 28px, background #F7F3EC beige.
Header: "Customers" pill, search pill, 4 avatars, filters (7D/30D/90D/YTD), date pill, black Export.
Main card "Promises to pay": big $96.3k, "4 customers", row of 13 dots
(9 kept / 2 due today / 3 upcoming).
Two cards below: blurred gradient card + teal #5A7A7A "Settlement field".
Key interaction: click "+" → centered action menu with 4 cards
(Chase overdue / Offer a plan / New invoice / Ask the agent), backdrop blur, hover lift.
Colours #111111, red #FF4D2E, teal #5A7A7A, gradient #FFD9C0 → #D9D0FF.
React + Tailwind + Framer Motion, count-up on $96.3k.
Pro tip: beige dashboard, $96.3k card on top, 2 cards below, centered 4-option menu on +.
```

---

## 6. 10 high-end transitions [T29]

Poora verbatim: `important_breakdown.md` line ~458. Core:
```
Build 10 transition demos (Framer Motion / GSAP):
1 dark-mode wipe (circular clip-path, NOT fade)
2 number odometer (digit translateY + spring)
3 text decode (scramble chars, resolve left→right)
4 drag lift (@dnd-kit, scale 1.05, shadow 0 20px 40px, rotate 2deg)
5 avatar fan-out (stagger + spring)
6 toast stack (slide up, behind scale 0.95/0.90, auto-dismiss 3s)
7 swipe actions (snap -120px, archive blue / delete red)
8 checkmark draw (stroke-dashoffset)
9 carousel depth (side cards scale .85, blur 4px, rotateY 15deg)
10 delete collapse (layout animation)
```

---

## 7. 11 microinteractions [T51]

Poora verbatim: `important_breakdown.md` line ~790. Core:
```
Build 11 microinteractions, each with WITHOUT / WITH comparison:
theme switch reveal (clip-path from toggle, 0.6s) · progress fill 220ms then tick ·
skeleton crossfade same bounds · live input requirements · elastic overscroll
(40px, drag ×0.3, spring stiffness 300 damping 20) · proportional swipe snap -120px ·
hold to confirm 1.2s · floating toolbar on selection · 12-particle burst 360ms ·
multi-file stack with badge · empty-state rise 220ms.
Same design, only motion differs.
```

---

## 8. PRISM liquid glass [T36]

Poora verbatim: `important_breakdown.md` line ~567. Core:
```
9 smoked-glass micro-interactions on black, 60fps SDF math
(sdCapsule, sdCircle, smin):
Liquid Copy · Hold to Delete · Slide to Pay · Voice Note · Elastic Volume ·
Share Bloom · Live Search · Cart Stepper · Theme Switch (Solar/Lunar).
Each: liquid fill proportional to progress, ✓ state at 100%.
```

---

## 9. 35-second animated ad (Ditch style) [T37]

```
Build a 35-second animated ad as a single HTML page (1920x1080).
Palette: yellow #F5FF00 intro/outro, cream #FFF6E9 middle.
Fonts: Clash Display / Bricolage Grotesque. Pure CSS/SVG blob characters.
GSAP timeline, auto-play + Play/Replay.
9 scenes: hook ($133) → months circle → gym → streaming → free trial → app →
math ($1,596/year) → solution (scan, cancel each, $0.00) → happy end.
Formula: Hook + Pain + Math + Solution + Happy End.
Record: fullscreen F11, screen capture, add caption in CapCut.
```

---

## 10. Video editor in Claude [T16]

```
Use yt-dlp to download my own video, Whisper to transcribe with word timestamps,
FFmpeg to cut silences over 0.3s and keep my best take per line,
add 2-3 word captions, duck music under voice,
then make 5 vertical 9:16 clips of the best moments with face tracking.
```

---

## 11. Gemini video analyst [T49]

Poora XML prompt: `important_breakdown.md` line ~753.
Quick version:
```
Analyse this video and return: quick summary, 5-7 main lessons, detailed breakdown,
how to use it, best quotes, visuals described, common mistakes, memory check,
what to learn next. My focus: <topic>. My level: <beginner/intermediate>.
```

Master prompt nikalne ke liye:
```
My focus: Extract the exact master prompt / code / tools shown in the video,
word by word. Ignore the rest.
```

---

## 12. 6 documents prompt (/docs) [T46]

```
Create a /docs folder with 6 files:
PRD.md (max 7 features, MVP scope)
TRD.md (pinned versions: React 18.3.1, Tailwind 3.4.1, Supabase, Clerk, Vercel)
APP_FLOW.md (Mermaid flowcharts, step-by-step journeys)
DESIGN_BRIEF.md (exact hex, fonts, spacing, anti-slop rules)
SCHEMA.md (tables, relations, RLS policies)
IMPLEMENTATION_PLAN.md (10-15 atomic tasks, each: Goal / Files / Acceptance / Do NOT)
```

---

## 13. Niche finder (business) [T50]

```
Find 10 micro-SaaS niches where people are already paying (check TrustMRR and
Acquire.com style listings). For each: what it does, price, why it works,
how hard to build (1-5), and how I'd differentiate. Rank by easiest first.
Do not suggest anything I'd have to invent demand for.
```

---

## 14. One-feature app [T50]

```
Design the smallest possible v1: exactly ONE core feature, buildable in 3 hours.
Give me: the single feature, the 3 screens, the data model, Stripe checkout,
and an explicit DO NOT BUILD list (auth extras, dark mode, teams, analytics,
notifications, settings...). Then give me the build order.
```

---

## 15. Launch content [T50]

```
Write my Day 1 launch content: 1 Instagram post (honest, no hype),
1 X post, 5 DM templates for the first 10 users, and a 7-day posting calendar.
Numbers must be real — if I have 0 users, say 0.
```

---

## 16. Kill / keep [T50]

```
Given these 14-day numbers (users, revenue, retention, signups), decide
KILL / KEEP / DOUBLE DOWN with explicit thresholds. Be blunt. If it can't
print cash, say kill.
```

---

## 17. Marketing prompts [T40]

```
CRO audit: look at my site and list why people don't buy — button visibility,
prices shown, trust signals, speed. Give the top 5 fixes, ranked by impact.
```
```
Pricing: my competitors charge $29 / $35 / $49. Recommend my 3 tiers with
positioning and one-line rationale each.
```
```
4-week marketing plan: Week 1 fix website + reviews, Week 2 local SEO + Google
profile, Week 3 launch offer + emails, Week 4 ads test + referrals.
Detail every task.
```
```
I need more website traffic. Pick the right marketing skills yourself, run them,
and give me 4 concrete actions this week.
```

---

## 18. 40 passive income / 30-day plan [T45]

```
Build me a 30-day launch plan for a $0-budget AI side income:
pick the niche, list free tools, Day 1-7 setup, Day 8-30 calendar,
monetization, 10 titles + 10 prompts, target first $100/mo in 90 days.
Be realistic about month-1 earnings.
```

---

## 19. Seed / fundraising [T13]

```
Act as a seed-stage fundraising team: research competitors, size the market,
find matching investors (stage, cheque size, thesis), write a business plan,
design a pitch deck, and draft personalised outreach emails. Show fit scores.
```

---

_Source: `important_breakdown.md` (verbatim) · `important_organized.md` §03._
