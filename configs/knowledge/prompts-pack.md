# PROMPTS-PACK.md — Saare Master Prompts, Ek Jagah

> Is setup ke private research archive se nikale gaye copy-paste prompts.
> Source: research notes aur SEO research (archive is repo ke bahar private hai).
> Har prompt **verbatim** hai (jaisa file mein tha). Sirf `[BRACKETS]` wali jagah badalni hai.
>
> **Kaise use karein:** neeche se prompt copy karo → Claude Code / v0 / Lovable / Gemini / Cursor mein paste karo → `[BRACKETS]` apni details se bharo.
> **Naya project?** Pehle §5 (planning docs) chalao, phir §1–4 (build), aakhir mein §11 (SEO).
> **Har prompt ke saath rules:** `rules.md` (design/code/security ke rules) already global rules mein add hone chahiye — tareeqa `rules.md` §12.

## 1. DASHBOARD / APP — master prompts (9)

Bade prompts hain — poora paste karo, adhoora nahi. Har ek ek complete page/app banata hai.

### 1.1 Talmo — Architecture Studio Dashboard

_Dark SaaS dashboard: Planner timeline, Reports (Recharts), Studio. `#0A0A0A` + lime `#D4FF4F`_

```
Build a premium dark-mode SaaS dashboard called "Talmo" - an Architecture Studio Management App.

BRANDING & LAYOUT:
- App name: Talmo, subtitle: "Holden + Moor"
- Top Navbar: Logo left, then tabs: Studio, Planner, Calendar, Tasks, Projects, Team, Reports
- Right side: Search bar (⌘K), Notification bell with dot, User avatar "NP", Black "+ New" button
- Font: Clean modern sans-serif, like Inter. Background: #0A0A0A dark, Cards: #141414 with 1px border #262626, rounded 16px.
- Accent colors: Lime green #D4FF4F for primary actions, Orange #FF6B2C for warnings, Blue #4F7CFF for links.

PAGE 1: PLANNER (Default view)
- Title: "Planner" + subtitle "View all scheduled items across teams"
- Top controls: Date pills for week: 16 Mon, 17 Tue (active), 18 Wed, 19 Thu, 20 Fri, with < > arrows. Filter dropdowns: Everyone, Architecture, Interiors, Landscape. View toggle: Timeline / Agenda. Button: "Export week"
- Main area: Weekly Timeline Grid. X-axis: Time 08:00 to 19:00. Y-axis: Team members list:
  Maren - 42h booked, Kofi - 40h booked, Lucia - 38h booked, Theo - 40h booked, Aldo - 41h booked, Ravi - 39h booked, Sadie - 36h booked
  Each row shows avatar + name + booked hours.
- Timeline bars (tasks):
  Maren: Library review 09:00-11:30, Fee proposal 13:00-15:00
  Kofi: Window schedule 10:00-12:30, Section drawings 14:00-16:30
  Lucia: Joinery details 09:00-11:00, Brick Slip 13:00-15:30
  Theo: Salthouse site visit 09:30-12:00, Planning pack 14:00-16:00
  Aldo: Roof options model 10:00-12:00, Mill Lane handover pack 14:00-16:00
  Ravi: Courtyard renders 09:00-11:30, Cafe night render 13:30-16:00
  Sadie: Invoices & timesheets 09:00-10:30
- Legend bottom: Booked (lime dot), Penciled (gray dot), Done (white dot), Followers
- Right sidebar: "Tue in numbers" - 42h booked, 17 Sessions, 2 Site visits, 1 Reviews, 4 Penciled. Below: "Still room" list with Maren 2h free, Lucia 2h free.
- Bottom toast notification: "Client call - Avonvale @ 15:00 moved to..." with Undo button.
- Hover on any bar should show tooltip with task details.

PAGE 2: REPORTS
- Title: "Reports" + subtitle "How the studio turns time into fees"
- Tabs: Hours logged, On time, Fees earned. Top right: "Export CSV" button + toggle: 6 weeks / 12 weeks
- Tab 1 - Hours logged:
  4 KPI Cards: Total 2,841h, Best week 251h (Week of 2 Nov), Latest week 235h (Week of 16 Nov), Hours per person 33.8h
  Below: 2 Charts side by side:
  Left: Line + Area chart "Hours logged - Every hour on a timesheet, billable vs non-billable" X-axis: 26 Aug to 16 Nov, Y-axis: 0h to 250h
  Right: Bar chart "By week - Hover a bar to read it" with bars for weeks 30 Aug to 16 Nov, values around 150h-250h
- Tab 2 - Fees earned (on click, same layout updates):
  4 KPI Cards: Total £227,573, Best week £20,782, Latest week £18,890, Hours per person 33.8h
  Left: Line chart "Fees earned - Invoiced, by week" Y-axis: £0 to £20,782
  Right: Bar chart "By week" same weeks
- Below charts: Section "Fee burn by project" - "A project spending faster than it progresses shows red" with list of projects and progress bars.
- All charts must be interactive, with hover tooltips, smooth animations.

PAGE 3: STUDIO (Overview)
- Show summary cards: Projects, Hours, Fees, Team availability for today.

TECH:
- Use React + Tailwind CSS + Recharts for charts + Framer Motion for animations.
- Make it fully responsive, pixel-perfect, dark mode only, with realistic dummy data for 7 team members, 12 weeks of data.
- Add micro-interactions: tab switching, hover states, animated number count-up on Reports.
```

### 1.2 High4Tech — AI-First Fintech Dashboard

_Light fintech dashboard, action-first: "Promises to pay $96.3k", + menu. Beige `#F7F3EC`_

```
Build a premium AI-First Fintech Dashboard - Light mode, clean, modern SaaS.

CONCEPT: "Your dashboard shows numbers. It should show the next move."

PAGE LAYOUT:
- Full page background: #FDFCF8 off-white, with soft pastel gradient blobs on right side (light pink, lavender, peach)
- Centered dashboard card with large border-radius 28px, soft shadow, background #F7F3EC beige
- Top header inside dashboard:
  Left: Pill button "Customers" with dropdown arrow
  Center: Search bar pill: "+ Search" with magnifier icon
  Right: 4 user avatars in a row: "RK", "MO", "AK", "JS" in small circles with different pastel colors, then a blue circular avatar with person icon
- Second row - Filters:
  Left: Time pills: 7D, 30D (active - dark pill with white text), 90D, YTD - in a light gray pill container
  Middle: Date range pill: Calendar icon + "Nov 1 - Nov 30"
  Right: Black button "Export" with download icon

MAIN CARD - PROMISES TO PAY:
- Large white card, rounded 20px, padding 24px
- Top row: Label "Promises to pay" in small gray text, with an arrow-up-right icon on right top corner
- Big number: "$96.3k" in 48px bold black font
- Subtext: "4 customers" in gray
- Below: A row of 13 small dots / progress indicators: 9 black dots, 2 red dots, 2 light gray dots
- Legend below dots: "9 kept" with black dot, "2 due today" with red dot, "3 upcoming" with gray dot
- Left side of card: A small dotted grid pattern in light blue/purple

BOTTOM CARDS ROW - 2 Cards side by side:
- Left card: Blurred / gradient card with peach and purple gradient, with text partially visible
- Right card: "Settlement field" card - Teal / slate blue background #5A7A7A, with small label "Settlement field" in white, and a blurred content area below

INTERACTION - THE KEY FEATURE:
- When user clicks on the "+" button in the center top, show a floating Action Menu / Command Palette popup in the center of the dashboard:
  Popup has 4 cards in a row, white background, rounded 16px, with subtle border and shadow:
    1. Card 1: Icon "→" arrow, Text "Chase overdue"
    2. Card 2: Icon "eye / half circle", Text "Offer a plan"
    3. Card 3: Icon "+", Text "New invoice"
    4. Card 4: Icon "flag / P", Text "Ask the agent"
  Top center of popup: Black circular X close button
- Background behind popup should be blurred (backdrop-blur)
- On hover, card lifts up with shadow and border turns black
- Clicking "Chase overdue" shows a toast: "Reminder sent to 2 customers"
- Clicking "Offer a plan" opens a small modal for payment plan
- Clicking "Ask the agent" opens AI chat drawer on right side

STYLE:
- Font: Inter / General Sans, clean
- Colors: Background #FDFCF8, Card Beige #F7F3EC, Black #111111, Red #FF4D2E for overdue, Teal #5A7A7A, Gradient peach #FFD9C0 to purple #D9D0FF
- Border radius: 20px-28px everywhere, soft shadows, no harsh borders
- Make it fully responsive, pixel-perfect, with Framer Motion animations for popup open/close and number count-up for $96.3k
- Use React + Tailwind CSS

EXTRA:
- Add a top marketing header above dashboard (for landing page version): Logo "High4Tech" with orange/black logo, subtitle "AI-First Product Design & Development Agency", headline "Your dashboard shows numbers. It should show the next move." with "next move" in orange color.
- Bottom: "Follow High4Tech for more"
```

### 1.3 2027 Digital Planner — "Alex's Planner"

_Bento grid personal dashboard: habits, today, life-wheel radar, 365-day grid. `#0E0E0E`/`#FF5C00`_

```
Build a premium Dark-Mode Personal Planner Dashboard for 2027 - "Alex's Planner" - Awwwards level, fully interactive, single-page app.

THEME & STYLE:
- Background: Deep black #0E0E0E with subtle orange-red gradient glow from top-left, like warm sunset.
- Cards: Dark charcoal #1A1A1A with 1px border #2A2A2A, rounded 20px.
- Accent: Bright Orange #FF5C00 for all active elements, progress bars, buttons, toggles.
- Secondary accent: Warm amber #FF8A3D for charts.
- Font: Inter, clean. All text white / light gray.
- Layout: Bento Grid - 4 columns, masonry style, with smooth animations.

TOP HEADER BAR:
- Left: Title "DEC 15" in huge 56px bold, below it "Good afternoon, Alex." in gray, and small text "2 days of daily check-ins done"
- Center: Circular Ring Chart: "44%" in center, label "December 2026" below, orange progress ring.
- Right: "CLEAR YOUR HEAD" widget: Input field with placeholder "buy valley flowers", below: small note "Meet Mom at 12pm - walk every 6pm" and orange button "Sort it ->"
- Top Right: Date pills: Today, and small search icon.

ROW 1 - HABIT TRACKERS (4 Cards):
1. WATER CARD: Icon drop, label "WATER", Big visual: Glass of water filling up, counter "2 / 8" with +/- buttons. Below: Progress bar orange, "Fill up the glass". On click +, water level animates up, counter increases.
2. SLEEP CARD: Icon moon, label "SLEEP", Big number "7.5h", subtext "7 night avg: 7.4h", small bar chart of last 7 nights sleep. Below: Slider to log sleep.
3. HABITS CARD: Label "HABITS", text "1/4 today", Checklist with custom orange checkboxes:
   - Move for 30 minutes
   - Read before bed
   - Phone down by 10
   - Plan tomorrow
   On check, item strikes through and progress updates.
4. READING CARD: Label "READING", Book "Atomic Habits", Big "0 / 20 pages", orange progress bar 0%, Button "+ Log pages"

ROW 2 - PLANNING & REFLECTION:
5. TO-DO / TODAY'S PLAN CARD: Title "TODAY'S PLAN" with tabs: Morning / Afternoon / Evening. List items with drag handle, checkbox, time:
   - Dentist 10am-10:45am
   - 90 min work: Finishing proposal
   - 30 minute walk
   - Schedule zoom w/ Frank
   Button: "Add task"
6. CHECK-IN CARD: Title "CHECK-IN", 3 sliders: Energy, Mood, Focus - each 1-10 slider with orange fill. Below: "3/4 check-ins this week"
7. ENERGY CARD: Title "ENERGY", Big number "5" and "12" below, label "No sugar on weekdays" + "Run 4x a week, still chipping away" + small line chart.
8. 2027 GOALS CARD: Title "2027", label "STEADY", subtext "Long run pace 10 min/km", Progress bar for "Run a half marathon". Below: "What is worth remembering today?" prompt box with input.

ROW 3 - WEEKLY & YEARLY VIEW:
9. WEEKLY CALENDAR CARD: Full width calendar grid: Mon 15 to Sun 21, Time slots 8am to 8pm. Events as orange blocks: "Lunch", "Gym", "Zoom w/ Frank", "Dinner with family". Drag to move events.
10. LIFE WHEEL CARD: Title "2027 - Life Wheel", Left: List with bars: Mind 6/10, Money 8/10, Family 8/10, Growth 3/10 - each with orange progress bar. Right: Radar / Spider Chart with 8 axes: Mind, Money, Family, Growth, Body, Fun, Work, Love - orange filled polygon.
11. YEAR GRID CARD: Title "THE YEAR IN NUMBERS", 365-day grid (GitHub-style contribution graph) - each day a small square, completed days filled orange, rest dark gray. Hover shows date.
12. WEEKLY SUMMARY CARD: Title "THE WEEK IN NUMBERS", Big "87" with small stats.

INTERACTIONS - MUST HAVE:
- All counters clickable: Water + / -, Reading + pages, Habits check.
- All data saves in localStorage, so refresh pe data na urey.
- Add task modal: Title, Time, Category.
- Smooth Framer Motion animations on every click.
- Fully responsive: On mobile, bento grid becomes single column stack.

TECH:
- Use React + Tailwind CSS + Recharts for Radar Chart + Framer Motion.
- Make it pixel-perfect, dark only, no light mode.
- Use realistic dummy data for Dec 15, 2026.
```

### 1.4 Mullion — Dashboard UI Kit

_50+ reusable components, highlight mode, dark/light toggle, 30 screens. `#D9FF00`_

```
Build a premium Dashboard UI Kit called "Mullion" - Dark mode first, with Light mode toggle, exactly like a real 50+ component library.

BRANDING:
- Background: Pure black #0A0A0A, with soft gray gradient
- Accent: Neon Lime #D9FF00 for highlights, labels, active states
- Font: Inter, clean, technical
- All cards: Dark #141414, 1px border #262626, rounded 16px

COMPONENTS TO BUILD (50+ Reusable Components - Each as separate React component):

1. PageTitle - "Overview" + subtitle "Wednesday, 25 November 12:03" + "New workflow" button on right
2. StatBlock - Big number "340", label "In queue", subtext "3.2x queued since 09:00"
3. RunChart - Dotted bar chart, white dots on black, X-axis time, with hover tooltip
4. InsightBar - Full width bar: "Only option for Lee Park is..." + button "Review this decision"
5. Tabs - Tabs: Today / 3 Days / This week / All, with active pill
6. WorkflowRow - Rows: "Review: onboarding", "Employee onboarding", "Review: 3 vendors" with status pills: Active, Paused, Drafts, Done + progress bars
7. ApprovalCard - Card with title "Okta admin for Leo Park", status "Waiting for approval", Decline / Approve buttons, avatars
8. SearchField - Search input with magnifier icon
9. SegmentedControl - Segmented buttons: Overview / Approvals / Workflow
10. WorkspaceSwitcher - Dropdown: "Dixi Agency" with avatar
11. UserCard - Avatar + Name + Role
12. NavItem - Sidebar items: Overview, Approvals, Workflow, Summary, Running, Archived
13. Button - Primary black/white + Secondary outline
14. LinkButton - Text link with arrow
15. Sidebar - Left nav, collapsible, with UserCard at bottom

MAIN DASHBOARD - OVERVIEW PAGE:
- Left Sidebar: Logo "Mullion", NavItems, SearchField at bottom, UserCard
- Top: PageTitle "Overview" + WorkspaceSwitcher + SegmentedControl
- Middle: 2 cards row - StatBlock (340) + RunChart
- Below: InsightBar
- Below: 2 columns - Left: WorkflowRow list (Tabs on top), Right: ApprovalCard list
- Yellow outline highlight mode: On click "Show components" button, show yellow dashed outline + yellow label on every component (PageTitle, RunChart, etc) like in video

THEME TOGGLE:
- Toggle: Dark / Light
- On Light mode: Background #F4F4F4, Cards white, Text black, same components, same layout, no change in spacing. Use CSS variables.

RESPONSIVE - SNAP THEM INTO ANY SCREEN:
- Toggle: Desktop / Tablet / Phone
- Desktop: Full layout with sidebar
- Tablet: Sidebar collapses to icons, 2-column grid becomes 1-column
- Phone: Sidebar hidden, cards stack vertically, Approvals page shows single column with Decline / Approve full width

30 SCREENS:
- Add a screens gallery: Show 30 screen thumbnails stacked with 3D perspective, like deck of cards. On hover, fan out. Labels: FIGMA, HTML, REACT pills at bottom.

PROMO SECTION (Landing):
- Headline: "Every box here is a real component." with "a real component." highlighted in lime background
- Second headline: "Dark or light. Same parts."
- Third: "Snap them into any screen."
- Fourth: "They build all 30 screens."
- Final CTA: Neon yellow discount card: "YOUR DISCOUNT - MULLION KIT - MLN-GVTQ-AC - Made for you when you open the site - APPLIED AUTOMATICALLY - dixi.agency/kit"

TECH:
- Use React + Tailwind CSS + Framer Motion for explode / fan-out animations
- Components must be truly reusable, not hardcoded HTML
- Make it pixel-perfect, 60fps, with dark/light toggle working instantly
```

### 1.5 Medical Center — Healthcare Dashboard

_Draggable + resizable widgets (AURA AI, staff, beds), Patient Flow Kanban, Bed Mgmt. `#2563EB`_

```
Build a premium Healthcare Dashboard called "Medical Center" - Light mode, clean, with fully Draggable + Resizable Widgets. HTML, CSS, JS concept but build in React + Tailwind.

TOP LANDING FRAME (For showcase video):
- Background: Pure black #000000
- Top bar: Left "@asib469632", Center pills: "HTML CSS JS", Right: "Dashboard concept"
- Center Headline: Small "HEALTHCARE DASHBOARD - WIDGETS" in gray, Big "Every doctor builds their own view" in white 64px bold, with "builds their own view" in light gray / italic serif
- Below: The actual dashboard UI in a white rounded card with shadow, centered
- Bottom caption changes per view, in white
- Bottom: 3 code file cards: index.html, widgets.css, widgets.js with dark code inside

MAIN DASHBOARD - MEDICAL CENTER:
- Left Sidebar: Logo "Medical Center" with blue cross icon, Search bar, Nav: Home, Patient Flow, Bed Management, Staff, Compliance, Settings. Bottom: "Log out" + User "Alexander"
- Top Header: Left: "Welcome, Dr. Morgan" + "Thursday, August 21" gray. Right: Icons: Filter, Bell, "+ New Patient" blue button
- Top Stats Row (4 small cards):
    1. Total Patients: 1,284
    2. Readmission: 87%
    3. Avg. Wait: 24m
    4. Something 24 hr

PAGE 1 - HOME / WIDGET DASHBOARD (Main Feature):
- Grid Layout: Draggable widgets, 12-column grid, with snap-to-grid.
- Widgets (All draggable + resizable):
    1. AURA AI CLINICAL ENGINE: Big widget with 3D network / brain mesh graphic in blue, Center "87%", Label "Aura AI Clinical Engine", Subtext "24m Avg response"
    2. STAFF COVERAGE: Bar chart widget, Bars: Emergency 94%, ICU 88%, Surgery 76%, Medicine 92%, Pediatrics 85% - Blue bars, with drag handle
    3. BED CAPACITY: Donut chart widget, "500 Beds", "85% Occupied", with legend: ICU, General, Emergency
    4. CRITICAL ALERTS: List widget, 3 alerts:
          - Orange card: "Low Staff - ICU" + "Resolve"
          - Red card: "Bed Shortage - Emergency" + "Resolve"
          - Yellow card: "Equipment - MRI" + "Resolve"
          - Button "View all"
    5. AI RECOMMENDATION: Widget with text "Move 2 nurses from Medicine to ICU" + Button "Apply"
- INTERACTION: When you drag a widget, other widgets "move aside and snap back into place" with smooth FLIP animation. Use GridStack.js logic or Framer Motion layout animation. Show drag handle on hover. Button "Reset Layout" on top.

PAGE 2 - PATIENT FLOW:
- Title: "Patient Flow"
- 4 Kanban Columns: Waiting (12), Triage (8), With Doctor (6), Discharged (24)
- Each column has patient cards: Name, Age, Condition, Time, Priority dot (Red/Yellow/Green), Avatar
- Example cards: "Gina Hudson - Chest pain", "Luna Park - Fever", "Ben Baxter - Fracture", "Ella Moore - Checkup"
- INTERACTION: Drag a patient card from one column to next stage, card lifts with shadow, column highlights blue on hover, count updates. Animate with smooth spring.

PAGE 3 - BED MANAGEMENT:
- Title: "Bed Management"
- Top Filters: All Beds, Available, Occupied, Cleaning
- Grid of Bed Cards: Bed 101 to Bed 140, each card shows Bed number, Ward (ICU / General), Status color: Green = Free, Blue = Occupied, Gray = Cleaning, Orange = Reserved
- INTERACTION: Click a Free bed -> Modal opens "Assign Patient" -> Select patient from dropdown -> Bed becomes Occupied, animates color change.

PAGE 4 - STAFF:
- Title: "Staff"
- Top: "AI Recommendation: Move 2 nurses to Emergency" + Button "Apply Suggestion"
- 6 Department Cards: Emergency 96%, ICU 98%, Surgery 87%, Medicine 92%, Pediatrics 88%, Oncology 84%
- Each card: Department name, Coverage %, Progress bar, Nurse avatars row (colored circles with initials)
- INTERACTION: On click "Apply Suggestion", nurses animate moving from Medicine card to Emergency card - avatars fly with Framer Motion, percentages update.

STYLE:
- Font: Inter, clean
- Colors: Background #F8F9FA light gray, Cards white, Primary Blue #2563EB, Success Green #22C55E, Warning Orange #F97316, Danger Red #EF4444
- Border radius: 16px cards, 12px buttons
- Shadows: Soft, subtle

TECH:
- Use React + Tailwind + Framer Motion for drag/resize/snap
- Use @dnd-kit for Patient Flow Kanban
- All data must be realistic dummy data, save layout in localStorage
- Make it fully responsive, pixel-perfect
```

### 1.6 Lumen — Fintech Landing Page

_Purple 3D debit card landing: Three.js particles, GSAP hero, Lenis scroll, mouse parallax. `#2A00FF`_

```
Build a premium Fintech Landing Page called "LUMEN" - Next-generation debit card. Awwwards-level, dark purple, 3D, cinematic.

THEME:
- Background: Deep purple gradient #2B00FF to #7A00FF to #0A00FF, with soft glow, stars / particles floating.
- Center: Large 3D Debit Card floating, tilted, with "Lumen" logo + chip + reflection.
- Font: Clean modern sans, white text, big bold headlines.
- Layout: Full-screen hero, no scroll needed for first view.

NAV BAR (Top):
- Left: Logo "Lumen" with small spark icon
- Center: Links: Services, How it works, Benefits, Contact - white, small
- Right: Button "Get the card" - white pill, black text

HERO SECTION:
- Top center small pill: "● New: Instant virtual card"
- Left side, middle:
  Big Headline: "Money that moves" (line 1) "with you" (line 2) - 72px bold white
  Subtext: "Pay, save, and send with no hidden fees. All in one app your whole money moves with you."
  Buttons row: [Get your card ->] black pill + [How it works] outline pill
- Right side / Center:
  3D Card: Dark purple/blue gradient card, with "Lumen" text bottom, chip on top left, contactless icon, glowing edge. Card floats with slow up-down animation, and rotates slightly on mouse move (parallax).
  Behind card: Large glowing white circle / halo ring, like sun rising, with water reflection below.
- Bottom right corner: Text: "Debit card of" / "the next-generation" in white, italic serif

3D EFFECTS (Three.js):
- Use Three.js for the card + particles.
- Background: Drifting particles / stars, slow movement.
- Card: Chrome-like reflection, rotates 5deg on mouse move, with smooth lerp.
- Camera: Slow dolly-in on load, from far to close in 1.5s with easeOut.

BELOW HERO (Scroll sections):
- Section 2: 3 Feature Cards: "No hidden fees", "Instant transfers", "Smart savings" - glassmorphism cards, blur, white border 10% opacity
- Section 3: Stats bar: "400k+ users", "4.9 rating", "$0 hidden fees"

ANIMATIONS:
- Use GSAP + Lenis for smooth scroll.
- Hero text fades up staggered 0.1s each.
- Card appears with scale 0.9 -> 1 + rotate.

TECH:
- Use React + Next.js + Tailwind CSS + Three.js (react-three-fiber)
- Make it fully responsive, mobile pe card center me aa jaye, text upar.
- Pixel-perfect, 60fps.
```

### 1.7 E-commerce UX Playground — "10 Design Tips"

_Interactive page: 10 UI/UX tips + live demos (sticky bar, total upfront, forgiving search…)_

```
Build an interactive E-commerce UX Playground page called "10 Design Tips for Better UI/UX" - Clean white background, with Before/After comparison for each tip.

HEADER:
- Top center pill: "10 Design tips for better UI/UX"
- Left list: 1) Sticky action bar 2) One primary button 3) Total price upfront 4) Live preview 5) Forgiving search
- Right list: 6) Icons need labels 7) Inline validation 8) Address autocomplete 9) Smart Defaults 10) Recently viewed
- Clicking a tip scrolls to its demo card.

DEMO CARDS - Each card has: Number, Title, Before (left, red X label) / After (right, green check label), and black Code bar at bottom with code snippet.

1. STICKY ACTION BAR:
- Demo product: Vanilla Whey $64.99, long scrollable description.
- BEFORE: Buy button scrolls away, user must hunt for it.
- AFTER: Sticky bottom bar: [position: sticky; bottom: 0; z-index: 50] with Price + Add to cart always visible. Label: "Always one tap away"

2. ONE PRIMARY BUTTON:
- BEFORE: 3 equal buttons: START FREE TRIAL orange, COMPARE PLANS blue, TALK TO SALES red
- AFTER: 1 primary black "Start free trial" + 2 secondary outline buttons "Compare plans" / "Talk to sales"
- Code: .primary { background: #111; color: #fff; } .secondary { background: transparent; border: 1px solid #ddd; }

3. TOTAL PRICE UPFRONT:
- BEFORE: Cart shows only Subtotal $64.99, Checkout shows Total $75.70 - surprise.
- AFTER: Cart shows Subtotal $64.99 + Shipping $6.71 + Tax $4.00 = Total $75.70, with "No surprise at checkout" badge.
- Code: const total = subtotal + shipping + tax;

4. LIVE PREVIEW:
- BEFORE: Input "Engraving: ALEX" + Save & Preview button needed.
- AFTER: Type in input, bottle mockup updates live on every keystroke, color dots (grey, black, orange, pink) change bottle color instantly.
- Code: engraving.addEventListener('input', e => preview.textContent = e.target.value)

5. FORGIVING SEARCH:
- BEFORE: Search "sneekers" -> "No results for sneekers"
- AFTER: Search "sneekers" -> Shows Sneakers, White sneakers, Running sneakers with product cards.
- Code: const fuse = new Fuse(products, { keys: ['name'], threshold: 0.4 })

6. ICONS NEED LABELS:
- BEFORE: Bottom nav with only icons: Home, Heart, Cart, User - confusing.
- AFTER: Bottom nav with icon + label: Home, Saved, Cart, Account. Show "Saved items" section.
- Code: <button aria-label="Saved items"><icon/><span>Saved</span></button>

7. INLINE VALIDATION:
- BEFORE: Form with Email, Password, Postal code, Create account - errors only after submit.
- AFTER: On blur, each field validates: Email sam@example.com green tick, Password weak red error, Postal code M5V 1J2 green tick. Show inline messages.
- Code: input.addEventListener('blur', () => validate(input))

8. ADDRESS AUTOCOMPLETE:
- BEFORE: 4 empty inputs: Street, City, Province, Postal code.
- AFTER: Type "123 King St W" -> Dropdown suggestion "123 King St W, Toronto, Ontario, M5H 1A1" -> Click fills all fields automatically.
- Code: <input autocomplete="street-address" /> <input autocomplete="postal-code" />

9. SMART DEFAULTS:
- BEFORE: Country blank, Quantity blank, Plan blank.
- AFTER: Country prefilled "Canada" (from locale), Quantity "1", Plan "Monthly" pre-selected. Badge: "Ready in one tap"
- Code: <option value="CA" selected>Canada</option>

10. RECENTLY VIEWED:
- BEFORE: Shop page with only "Best sellers" - user loses product.
- AFTER: Shop page with "Recently viewed" row: Chocolate Whey, Vanilla Whey, Coconut - Clicking goes back to product.
- Code: localStorage.setItem('recent', JSON.stringify(recent))

STYLE:
- Font: Inter, Cards white, rounded 16px, shadow, Before = light red border, After = light green border, Code bar = black #111 with white mono text.
- Use React + Tailwind, all 10 demos must be actually functional, not just images.
- Add "Save this" CTA at end.
```

## 2. MOTION & INTERACTION — transitions, micro-interactions, glass

Ek hi design, sirf motion change — isliye premium lagta hai. (Rules: `rules.md` §1.7)

### 2.1 10 High-End Transitions

_Dark-mode wipe, odometer, text decode, drag lift, toast stack, checkmark draw, carousel depth…_

```
Build a premium Interactive Playground page called "10 High-End Transitions AI Won't Do Unless You Ask" - White background, clean, Awwwards-level.

TOP HEADER:
- Title at top center: "10 High-End Transitions" in bold black, subtitle: "AI Won't Do Unless You Ask" in smaller gray
- Left side list: 1) Dark mode wipe  2) Number odometer  3) Text decode  4) Drag lift  5) Avatar fan-out
- Right side list: 6) Toast stack  7) Swipe actions  8) Checkmark draw  9) Carousel depth  10) Delete collapse
- As user scrolls / clicks each number, demo card in center updates.

CENTER DEMO CARD - White card 600x400, rounded 24px, shadow, centered:

1) DARK MODE WIPE:
- Top: Toggle pill with sun/moon icon. Text below: "Same page, new mood."
- On toggle, animate a black blob expanding from toggle position like ink wipe, covering whole card in 0.6s with circular clip-path. Then invert text to white on black. Use Framer Motion + clip-path circle animation. NOT a simple color fade.

2) NUMBER ODOMETER:
- Big number center: "1,248" in 64px bold.
- On click "Animate", number rolls like slot machine / odometer: 1,248 -> 3,905 -> 11,905 -> 12,640. Each digit rolls vertically with spring physics, not just count-up. Use digit-by-digit translateY animation.

3) TEXT DECODE:
- Text: "Details make the product"
- On hover / on load, each letter scrambles through random characters "!@#$%^&*<>_" for 0.8s then resolves to correct letter, one by one left to right. Like hacker decode effect. Color: scrambling chars in orange/red, final in black.

4) DRAG LIFT:
- Show a list of 4 tasks:
  Write the script - Monday - Orange icon
  Record the voice - Tuesday - Purple icon
  Pick the thumbnail - Thursday - Blue icon
  Send for review - Friday - Green icon
- Cards are draggable with @dnd-kit / Framer Motion drag. When dragging, card lifts up: scale 1.05, shadow 0 20px 40px, rotate 2deg, other cards smoothly slide to make space with layout animation. On drop, spring back.

5) AVATAR FAN-OUT:
- Show 5 avatars stacked overlapping in a row (peach, blue, green, yellow, pink circles with faces)
- On hover, avatars fan-out with stagger: each moves out with spring, gap increases, scale up, rotate slightly. On hover off, collapse back to stack with overlap -15px.

6) TOAST STACK:
- Show 3 toasts stacked:
  Upload complete - blue icon
  New comment - purple icon
  Changes saved - green check icon
- On "Show toasts" button, toasts slide in from bottom one by one with stagger 0.1s, stack with slight scale down for behind ones (0.95, 0.90). On click X, toast slides out and remaining stack collapses up smoothly. Auto-dismiss after 3s.

7) SWIPE ACTIONS:
- Show list rows: Team offsite, Video ready, New playlist
- On swipe left (drag left) on a row, reveal 2 action buttons underneath: "Archive" in blue, "Delete" in red. Row follows finger with drag, snaps to -120px. On swipe back, hides. Use Framer Motion drag="x" with dragConstraints.

8) CHECKMARK DRAW:
- Center: Large circle outline + checkmark.
- On click "Complete", animate SVG path drawing: first circle draws around in 0.5s (stroke-dashoffset), then checkmark draws in 0.4s with easeOut. Color green #22C55E, stroke width 4. Add small scale pop at end.

9) CAROUSEL DEPTH:
- Show 5 cards in carousel: Halo (orange), Orbit (blue), Tide (green), Bloom (pink), Dawn (yellow) - each with icon.
- Active card in center: scale 1, z-index 10, sharp.
- Side cards: scale 0.85, blur 4px, opacity 0.6, translateX -80px / +80px, rotateY 15deg with perspective.
- On arrow click / drag, carousel rotates with spring, depth effect - use 3D transform.

10) DELETE COLLAPSE:
- Show list: Cover photo, Old draft, Final voiceover, Script - each with icon and size.
- On click delete icon on "Old draft" row, row flashes red, then collapses: height animates to 0, opacity to 0, margin to 0 in 0.4s with AnimatePresence, remaining rows slide up smoothly to fill gap. No jump cut.

TECH:
- Use React + Tailwind CSS + Framer Motion for ALL animations.
- Do NOT use simple CSS fade. Every animation must use spring physics: stiffness 300, damping 30.
- Add a left sidebar with all 10 names, clicking switches demo.
- Add "Save this" CTA at bottom.
- Make it fully responsive, pixel-perfect, 60fps.
```

### 2.2 11 More Microinteractions (Part 2)

_Theme switch wipe, progress 220ms, skeleton crossfade, elastic overscroll, hold 1.2s, particles 360ms…_

```
Build an interactive showcase page called "11 More Microinteractions - Part 2 - Better websites through motion" - With colorful grid backgrounds (orange, green, blue, purple) like in reference.

HEADER:
- Top: "PART 2" pill, Title "11" in 120px bold, subtitle "same design · only motion changes"
- List of 11: 01 Theme switching, 02 Progress indicators, 03 Skeleton transition, 04 Input feedback, 05 Elastic overscroll, 06 Swipe actions, 07 Hold to confirm, 08 Floating toolbar, 09 Particle feedback, 10 Multi-selection stacking, 11 Empty-state transition

FOR EACH OF THE 11, build a demo card with WITHOUT (left) vs WITH (right) side-by-side comparison, same design, only motion changes:

01 THEME SWITCHING:
- WITHOUT: Instant theme change with flash.
- WITH: Reveal new theme from exact toggle center with expanding circular clip-path, origin = toggle center, 0.6s ease. Card: Appearance / Density Comfortable / Accent Blue.

02 PROGRESS INDICATORS:
- WITHOUT: Step tick appears instantly.
- WITH: Fill line from completed step to next node in 220ms, then tick appears. Steps: 1 Details, 2 Team, 3 Review, Button Next. On Next click, animate fill -> next node.

03 SKELETON TRANSITION:
- WITHOUT: Skeleton disappears in flash, layout shifts.
- WITH: Placeholders fade into real content, same bounds, no layout shift. Cards: Website redesign 72%, Mobile app 45%, Brand refresh 90%, Q3 planning 30%. Use crossfade with same height/width.

04 INPUT FEEDBACK:
- WITHOUT: Validate only after submit.
- WITH: Show password requirements live as user types: 12+ characters, Contains a number, Contains a symbol. Each turns green with tick when met. Strength bar: Weak (red) -> Strong (yellow) -> Good (green).

05 ELASTIC OVERSCROLL:
- WITHOUT: List hits hard stop at end.
- WITH: At end of list, allow 40px overscroll with resistance (drag * 0.3), then spring back with stiffness 300 damping 20. List: Completed 9 done - Fix nav bug, Update pricing, QA checkout, Ship changelog, Release notes, Design sync, Close sprint, with "end of list" + "boundary" labels.

06 SWIPE ACTIONS:
- WITHOUT: Archive button appears instantly.
- WITH: Drag to reveal - drag -> reveal -> snap. Inbox list: Sprint 14 planning, Design review requested, Brief comments, Invoice #208 paid, Weekly digest. On drag left, reveal blue Archive button proportionally to drag distance, snap at -120px.

07 HOLD TO CONFIRM:
- WITHOUT: Single click deletes.
- WITH: Hold 1.2s to confirm. Button "Hold to delete - 1.2s" fills red left to right, shows countdown 1.2s -> 0.4s -> 0s. Early release cancels and springs back. Full hold shows "✓ Deleted". Modal: "Delete project? This project and its 48 tasks will be removed."

08 FLOATING TOOLBAR:
- WITHOUT: No toolbar on selection.
- WITH: On text selection, show floating toolbar anchored to selection bounds. Text: "Project brief - QA signs off on Wednesday. Launch next Friday with the pricing page update." Toolbar: B / I / Link, appears above selected text, follows selection.

09 PARTICLE FEEDBACK:
- WITHOUT: Checkbox ticks silently.
- WITH: On complete, spawn 12 tiny particles from checkbox, burst outward, fade in 360ms. Task: "Ship homepage redesign - Due today · Web" with green checkbox.

10 MULTI-SELECTION STACKING:
- WITHOUT: Dragged files stay separate.
- WITH: When dragging 3 files, gather them into one stack with badge "3 files". Files: FIG wireframes.fig, PDF brief.pdf, ZIP assets.zip, KEY roadmap.key, MD notes.md, SVG logo.svg. Drop into Archive folder (12 items) - stack animates into folder.

11 EMPTY-STATE TRANSITION:
- WITHOUT: Empty state appears instantly with jump.
- WITH: Last item collapses in 200ms, then empty state rises in 220ms. Tasks: "Review launch checklist - Today" with checkbox. On complete, show "✓ You're all caught up - View completed tasks" with smooth collapse -> rise.

FOOTER:
- "Same design, same features, a completely different feel." + List of 11 again + "Save these 11 for your next website."

TECH:
- Use React + Tailwind + Framer Motion for all animations. Use spring physics everywhere: stiffness 300, damping 30.
- Each demo must be actually functional, not images.
- Backgrounds: Alternate orange #FF7A00, green #00E500, blue #2563EB, purple #8B00FF grid pattern with thin lines.
- Make it fully responsive, pixel-perfect, 60fps.
```

### 2.3 PRISM — Smoked Optical Glass (9 liquid-glass demos)

_Pure JS + SDF math: Liquid Copy, Hold to Delete, Slide to Pay, Voice Note, Elastic Volume…_

```
Build a premium showcase page called "PRISM - Smoked Optical Glass" - 9 Liquid Glass Micro-interactions, all in pure JS + SDF (Signed Distance Field) math, 60fps.

GLOBAL STYLE:
- Background: Pure black #000000
- Center: Each demo on its own full screen section, with Title on top in white 48px bold (e.g. "Liquid Copy", "Hold to Delete")
- Below demo: A fake code editor window, dark #121212, with file name top-left (copy.js, hold.js, etc), and "60 fps - sdf" top-right, code in mono font with syntax colors.
- Below code: Small caption "Smoked Optical Glass"
- All pills: Glassmorphism - backdrop-blur, semi-transparent dark with 1px white 15% border, inner highlight, liquid-metal shine, rounded-full (999px), with realistic caustics / bubbles.
- Core technique: Use SDF functions: sdCapsule, sdCircle, smin for smooth liquid merging, and SVG filters for gooey effect. Do NOT use simple CSS transitions - use spring physics + distance-field math.

1. LIQUID COPY - file: copy.js
- Pill: [Copy icon] zerowing.in/v2 - dark glass.
- On click: Pill melts / splits - a liquid blob drops down with gravity, then morphs into blue pill "✓ Copied", top small pill appears "Clipboard ready" fading in.
- Add small bubbles particles rising.
- Code logic: const pull = easeInOutCubic(sepT, 0.05, 0.70); const snap = easeOutBack(sepT, 0.52, 1.16); const chipY = lerp(40, 9, smoothstep(sepT, 0.42, 0.78)); Use sdCapsule for base, sdRoundBox for chip, smin to merge.

2. HOLD TO DELETE - file: hold.js
- Pill: [Trash icon] Hold to delete
- On press-and-hold: Red liquid fills from left to right, showing percentage "23%", "66%" above.
- Fill uses: const p = clamp(this.progress * dt); const amp = easeInCubic(p, 0.5, 0.40) * 2; const bump = sin(p * PI) * 5.0;
- At 100%: Morph to solid red pill "✓ Deleted", with burst bubbles.
- If released early, liquid springs back to 0%.

3. SLIDE TO PAY - file: slide.js
- Pill: [-> arrow] Slide to pay - $48, dark glass with green tint.
- Drag thumb left to right: Green liquid trail follows thumb, text changes to "Release to confirm" when >80%.
- On release at >80%: Morph to green pill "✓ Paid - $48" with success bubbles. If released early, springs back.
- Code: const frac = clamp((px - TRACK_MIN) / TRACK_SPAN); const swell = sin(frac * PI) * 5.0;

4. VOICE NOTE - file: voice.js
- Pill: Mic icon + waveform bars + timer 0:00
- On hold: Label "Listening" in red above, waveform animates with audio energy, timer counts 0:00 -> 0:02, pill glows red.
- On release: Morph to red pill "✓ Sent - 0:02"
- Code: const env = 0.55 + 0.45 * sin(t * 2.0); const wave = 6 + 12 * env * sin(x * 0.5); const breathe = clamp(peakEnergy - 10, 0.30, 0.85);

5. ELASTIC VOLUME - file: volume.js
- Pill: [Speaker] Volume 52% - slider.
- Drag: Pill stretches like rubber-band, overshoots, wobbles with spring. At 0% shows mute icon, at 100% shows "Max boost" above, blue fill.
- On release: Springs back to normal shape with elastic oscillation.
- Code: const over = clamp(abs(over), 0, 30); const w = BASE_W + abs * 30; const h = BASE_H - over * 0.5;

6. SHARE BLOOM - file: share.js
- Pill: [Share icon] Share
- On click: 4 small circular orbs bloom out in arc - Link, Mail, Send, Message icons, with liquid merging effect (metaballs).
- On click one orb: Others shrink and disappear, main pill morphs to blue "✓ Air sent"
- Code: const orb = lerp(CX, orb, p); const k = lerp(34, 10, smoothstep(sig, 0.45, 0.85)); Use sdCircle for orbs, smin to merge with main pill.

7. LIVE SEARCH - file: search.js
- Pill: Search bar, placeholder empty.
- On typing "Liquid glass": A small bubble above shows "3 matches" with green dot, pill expands slightly, result bud grows.
- On Enter: Morph to green pill "✓ 3 found"
- Code: const bud = lerp(PILL, 12, smoothstep(budT, 0, 1.15)); const budX = lerp(24, 24, smoothstep(budT, 0, 1.15));

8. CART STEPPER - file: cart.js
- Pill: "Add to Bag - $24" with - and + buttons.
- On + click: Number pops with nudge, "+1" floats up in yellow, total updates: 1·$24 -> 2·$48 -> 3·$72, pill stretches slightly on each click (kick).
- On final: Morph to orange pill "✓ 3 in bag"
- Code: const nudge = this.nudgeSpr.step(dt); const shiftX = nudge * 6.0; const capX = CX + shiftX + side * (w - 0.5 * 22 + abs * 14);

9. THEME SWITCH - file: theme.js
- Pill: Toggle with Sun (Solar) left, Moon (Lunar) right, labels "Lunar" / "Solar".
- On drag / click: Pill stretches like liquid crystal, sun/moon rotates 135deg, morphs between yellow sun and white moon.
- Top label switches: "Solar Eclipse" <-> "Lunar Eclipse"
- Code: const p = clamp(this.posSpr.step(dt)); const vel = Math.abs(this.posSpr.vel); const stretch = clamp(vel * 0.65, 0, 5.0);

FINAL SECTION:
- Grid 3x3 showing all 9 final states: Copied, Deleted, Paid $48, Sent 0:02, Volume 100%, Air sent, 3 found, 3 in bag, Lunar/Solar
- Title: "Smoked Optical Glass" + CTA: "Comment PRISM for all 9"

TECH:
- Use React + Tailwind + Canvas / SVG SDF for liquid effects, Framer Motion for springs.
- All 9 must be actually functional, not images.
- 60fps, no lag, use requestAnimationFrame.
```

### 2.4 Scroll 3D Website (Three.js + GSAP ScrollTrigger + Lenis)

_Wireframe torus + 300vh pin + 5 text sections. Mobile pe test zaroor karo (cheap phones 13fps)._ (Turn 31)

```
Build a single-page website with scroll-driven 3D animation.

TECH STACK - Use exactly these 3:
1. Three.js for 3D scene
2. GSAP ScrollTrigger for scroll animations
3. Lenis for smooth scrolling

3D SCENE:
- Create a black wireframe torus knot / donut shape in center, using Three.js
- Material: Wireframe, color #000000, on light gray #EDEDED background
- Shape should be large, centered, floating

SCROLL BEHAVIOR:
- Use GSAP ScrollTrigger + scrub: true
- On scroll down, rotate shape on X and Y axis forward
- On scroll up, reverse rotation
- Scroll should be pinned for 300vh (3 screens tall)
- Add text sections that fade in/out as you scroll:
  Section 1: "Make your website move as you scroll"
  Section 2: "Three.js - Draws 3D in browser"
  Section 3: "GSAP ScrollTrigger - Links rotation to scroll"
  Section 4: "Lenis - Smooth scrolling"
  Section 5: "Three tools. One site that feels alive."

SMOOTH SCROLL:
- Integrate Lenis with GSAP ticker for buttery smooth scroll
- Use lenis.on('scroll', ScrollTrigger.update)

PERFORMANCE:
- Optimize for mobile: Reduce pixel ratio to max 1.5, reduce geometry segments on mobile
- Test for 60 FPS on flagship, avoid lag on low-end devices

STYLE:
- Background #EDEDED light gray, Black text, Minimalist, Awwwards style
- Font: Inter, bold headings
```

## 3. VIDEO PRODUCTION — animated ads, trailers, studio

Video editor nahi — **HTML website** jo auto-play hoti hai, phir screen record. (Tareeqa `rules.md` §6)

### 3.1 Ditch — 35-sec animated ad (9 scenes)

_Hook → Pain → Math → Solution → Happy End. GSAP timeline, pure CSS/SVG characters, `#F5FF00` + `#FFF6E9`._

```
Isko Claude / Cursor me paste karo, wo poori animated website bana dega:
Build a 35-second animated ad for an app called "Ditch" - a subscription tracker. This is NOT a normal website, this is a VIDEO that plays automatically like a cartoon ad. Full screen 1920x1080.

STYLE:
- Background: Bright Neon Yellow #F5FF00 for intro/outro, Soft Cream #FFF6E9 for middle scenes
- Font: Extra bold, chunky, like Clash Display / Bricolage Grotesque. Black text #111111
- Characters: Cute 3D-ish blob characters with eyes, blush, tiny arms - made in pure CSS/SVG, no images.
- Animations: Use GSAP Timeline, everything auto-plays on load, no clicks needed. Add a Play / Replay button at top.

TIMELINE - Scene by scene, auto-advance:

SCENE 1 (0-3s) - HOOK:
- Yellow bg. Small white card in center scales in.
- Text types in: "You're paying for stuff you forgot."
- Card shows: Subscription list: Gym $50, Streaming $48, Free trial $20, App $15
- Then card flies away, giant text zooms in: "$133" with bounce + motion blur, then "/month" sticker pops.

SCENE 2 (3-6s):
- Yellow bg, months circle around: JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC rotating around "$133"
- Text below: "Where's it going?"

SCENE 3 (6-10s) - GYM:
- Cream bg. A kettlebell character with red headband, sleepy eyes, drops from top with bounce.
- Text right: "A gym you went to" + "twice." in yellow highlight.
- Price tag pops: "$50/mo"
- Kettlebell blinks, looks guilty.

SCENE 4 (10-12s) - STREAMING:
- 3 TV characters (purple) - one sleeping, one eating popcorn, one smiling - slide in from left with stagger.
- Text: "Three streaming apps."
- Price: "-$48"

SCENE 5 (12-14s) - FREE TRIAL:
- Red price tag character "FREE" with happy face, swings on a string from top.
- Text: "A free trial that wasn't."
- Tag flips to show "FREE" crossed, face becomes evil / sneaky, "$20" appears.

SCENE 6 (14-17s) - APP:
- Purple app icon character, sleepy, with "Zzz", calendar behind shows "MAR 2026"
- Text: "And an app you opened once. In March."
- Price: "$15"

SCENE 7 (17-20s) - MATH:
- Cream bg. Left list: 12 months x $133.
- Right: Big counter animates: $0 -> $1,596 with odometer roll.
- Text: "That's almost $1,596 /year" with "/year" in yellow highlight sticker.

SCENE 8 (20-28s) - SOLUTION - DITCH APP:
- Yellow bg. Logo: Scissors icon + "Ditch" text.
- App UI mockup slides in: Top bar "Scanning 1,284 transactions 27% -> 100%"
- 4 cards appear: Gym $50, Streaming $48, Free trial $20, App $15, each with "Ditch" button.
- On click (auto): Scissors animation cuts each card, card flies off screen with paper-cut effect, total at top drops: $133 -> $83 -> $35 -> $15 -> $0.00
- Show toast: "Scan complete: 4 found"

SCENE 9 (28-32s) - HAPPY END:
- Black pocket graphic opens, coins / notes fly into pocket.
- Text: "$1,596 /year" + pocket closes.
- Final screen: Yellow bg, Big scissors + "Ditch", below: "Keep what you use." with "use." in black pill highlight.

TECH:
- Use React + Tailwind + GSAP Timeline for all scenes.
- Use a master GSAP timeline with .to() for each scene, with labels.
- Add controls: Play, Pause, Replay, Timeline scrubber at bottom (like video editor timeline).
- Export: Make it work in fullscreen, hide cursor.
- All characters must be pure CSS/SVG, no external images.
```

### 3.2 Fact or Hype — 30-sec cinematic trailer

_Dark, film grain, letterbox; HYPE/FACT stamps; fal.ai Veo. Prompt: "Make a 30-sec trailer…"_

```
Create a 30-sec cinematic trailer for "Fact or Hype" in Claude:
- Style: Dark, moody, film grain, letterbox
- Scenes: 1) Man at laptop at night 2) Person alone in dim room 3) Investigation board with photos + red threads
- Text overlays: "EVERY TOOL PROMISED THE FUTURE" -> Red stamp "HYPE" -> Yellow stamp "FACT" -> Final title "FACT OR HYPE"
- Voiceover: Deep cinematic trailer voice: "Every tool promised the future. Some were hype. Some were fact. Which one is this?"
- Music: Tense, low strings, builds up
- Generate with fal.ai Veo model, cost under $10
```

### 3.3 OpenMontage — 4-agent AI production studio

_`/produce "topic"` → Researcher → Scriptwriter → Voice → Editor. fal.ai MCP + FFmpeg; cost < $15/video._

```
Isko Claude Code me paste karo, ye tumhare liye poora studio bana dega:
Build an AI Video Production Studio system in Claude Code called "OpenMontage" - It works like a real production team with 4 AI agents:

AGENT 1 - RESEARCHER:
- Role: Researcher monster with clapperboard icon
- Task: When I give a topic, search web, Reddit, YouTube, find 5-10 real facts, stats, stories. Output a Research Doc with sources.
- Prompt: "Research [TOPIC] and give me 10 surprising facts with sources"

AGENT 2 - SCRIPTWRITER:
- Role: Scriptwriter monster with paper icon
- Task: Take Research Doc and write a cinematic trailer script in "Fact or Hype" style.
- Structure: HOOK (3 sec) -> PROBLEM (10 sec) -> 3 HYPE examples -> TWIST -> FACT reveal -> CTA
- Style: Punchy, dramatic, short sentences, like movie trailer voiceover.
- Output: Scene-by-scene script with Visual + Voiceover + Text Overlay for each scene.

AGENT 3 - VOICE ARTIST:
- Role: Voice artist monster with mic icon
- Task: Take script and generate voiceover using fal.ai / ElevenLabs.
- Voice: Deep cinematic male trailer voice, slow, dramatic pauses.
- Output: MP3 file per scene, named scene_01.mp3, scene_02.mp3...

AGENT 4 - EDITOR:
- Role: Editor monster with keyboard icon
- Task: Take script + voiceover + generate video clips using fal.ai (Veo / Kling models) for each scene.
- Edit: Cut on beat, add FACT (yellow stamp) / HYPE (red stamp) overlays, add film grain, letterbox bars, captions.
- Output: Final MP4 1920x1080, 30 sec, with timeline.

ORCHESTRATOR:
- Create a single command: /produce "Fact or Hype: [TOPIC]"
- When I run it, it should run all 4 agents in order: Research -> Script -> Voice -> Edit, and show progress like:
  Researcher: Done
  Scriptwriter: Done
  Voice artist: Done
  Editor: Rendering...
- Use fal.ai API for video generation. Show cost after each step: "Video cost $9.41, Session cost $12"
- Save everything in a Notion-style dashboard: "What's up next, Tunde?" with project cards.

EXAMPLE PROJECT TO TEST:
Topic: "Fact or Hype: Every tool promised the future"
- Research: Find 5 tools that promised future but failed
- Script: 30-sec cinematic trailer with scenes: Man at laptop at night, Person alone in dim room, Investigation board with red threads
- Voice: Cinematic trailer voiceover
- Edit: Add FACT / HYPE stamps, end title "FACT OR HYPE"

TECH:
- Use Claude Code Subagents for each role
- Use fal.ai MCP for video generation
- Use FFmpeg for final editing / merging
- Keep total cost under $15 per video, show cost breakdown
```

### 3.4 "That's crazy" — showcase page (7 websites on a monitor)

_Desk + monitor slideshow + wavy text. Prompt:`

```
Build a "That's crazy" inspiration showcase page - Dark room, desk with hourglass, monitor in center showing 7 websites in slideshow, each website fullscreen on monitor for 1 sec, with URL on top in mono font. Add "That's crazy" wavy text animation on first frame, and "just for inspiration" caption bottom.
```

### 3.5 One-line video edit workflow

_yt-dlp → Whisper → FFmpeg → Motion → export. (Sirf apni / copyright-free videos par.)_

```
Use yt-dlp to download my own YouTube video, then use Whisper to transcribe it, then use FFmpeg to cut it into 3 Shorts under 60 seconds, add captions with Motion Skills, and export with HyperFrames. My video URL is: [apni video ka link]
```

## 4. DESIGN SYSTEM / STYLE — Apple, 7 website styles, 17 animation styles

Slop bhagao. (Slop ke 17 tells + polish tips: `rules.md` §1)

### 4.1 Apple-Design skill — install + use (4 steps)

_12 design skills test hue, sirf apple-design (17 principles) ne slop fix kiya._

```
*Step 1 - Install:*
# Claude Code me
/plugin install apple-design
# Ya GitHub se
git clone https://github.com/emilkowalski/apple-design-skill.git
*Step 2 - Mandatory bana do (Remy jesa):*
Claude ke `CLAUDE.md` file me ye line add karo:
MANDATORY RULE: For EVERY website, landing page, dashboard, email, or PR brief you build, you MUST first use the apple-design skill. Follow its 17 Apple design principles. Do NOT build without it.
*Step 3 - Website banate waqt prompt:*
Use the apple-design skill to build my website.

MY IDEA: [Yahan idea likho - jaise "A SaaS dashboard for doctors"]

Follow Apple's 17 design principles from WWDC26:
- Spacing: Generous white space, 8px grid, no cramped sections
- Typography: Use SF Pro style - Large bold headlines (48-72px), small body text (16-17px), no italic serif headlines
- Color: Mostly black / white / gray, color used sparingly for ONE action only. NO purple-blue gradient, NO glowing gradients, NO rainbow stripes
- Corner Radius: Consistent - all cards same radius (e.g. 16px), all buttons same radius (e.g. 999px pill), corners must match
- Hierarchy: One clear primary action per screen, everything else secondary
- Alignment: Text centered where Apple centers it, left-aligned where Apple left-aligns it, consistent margins
- Imagery: Real product screenshots, not abstract 3D blobs
- Motion: Subtle, springy, 0.3s ease, no bouncy overshoot

First, review my current design and list issues like: "italic serif = slop", "stripes + 3 radii", "corners don't match" - then rebuild it in Apple style with 17/17 score.
*Step 4 - Pehle wali Slop Site ko fix karne ka prompt:*
Use apple-design skill to review this site: [Screenshot / URL paste karo]
Find all AI slop issues: purple gradients, italic serif, mismatched corners, 3 different radii, colored stripes, cream background trying to look expensive.
Fix each one and rebuild it in Apple style - clean, trustworthy, professional.
```

### 4.2 7 Website Styles — reference builds

_PRIVILEGE · Shopify Sidekick · TWOMUCH · NOOMO LAB · ANDRE FONT · EFFEPINNA · DAIKI FUJITA_

```
*Agar tumhe sirf 1 style chahiye to uska prompt use karo:*

*1. PRIVILEGE Style:*
Build a brutalist landing page like howtotalkowhitekidsaboutracism.com - Full bright blue #2B00FF background, giant white text "PRIVILEGE" in 140px bold condensed, center a cutout photo of a person, small black text top-left "Vol. 1", bottom small text "Unmask Your Heroes". No gradients, no shadows, raw bold typography.
*2. SHOPIFY Sidekick Style:*
Build a fantasy storybook landing page like Shopify Winter 2026 - Dreamy illustration background with clouds, stars, sparkles, a fairy on left, orange cat on right, pink glow at bottom. Big serif text "Sidekick" at bottom center in white with soft shadow. Use Midjourney-style illustration, warm pink lighting.
*3. TWOMUCH Collage Style:*
Build a maximalist collage website like twomuch.studio - White background, no grid. Scatter 15+ random images: sports car, strawberries, yellow card, car stereo, 3D shapes, all rotated -10deg to 15deg, overlapping, with drop shadows. Center small text "TWOMUCH". On scroll, images move at different speeds (parallax).
*4. NOOMO LAB Style:*
Build a 3D configurator landing like labs.noomoagency.com - White background, giant black text "NOOMO LAB" top, "CONFIGURATOR 3D" bottom mirrored. Center: A glowing 3D orb / blob in pink-purple with glass material, rotating slowly with Three.js. Text should distort / mirror when orb moves.
*5. ANDRE FONT Style:*
Build a typographic playground like andrefont.com - Full page 3 horizontal bands: Top Yellow #FFD500 with huge white bubbly text "Andre", Middle Yellow with black text "Andre", Bottom Pink #FF7EB6 with black text "About". Font is the hero, make the font bouncy, rounded, playful. On hover, letters wobble with spring physics.
*6. EFFEPINNA Style:*
Build a playful 3D character site like effepinnastudio.com - White background, 2 low-poly 3D characters dancing with GSAP, one big one small, wearing black t-shirts with "Effepinna" logo, green caps. Characters loop a dance animation, follow mouse slightly. Top center small green text "DROP 'IN' FOR THE LINKS".
*7. DAIKI FUJITA Style:*
Build an abstract crystal site like daikifujita.com - Dark gray #111111 background, floating glass crystals / shards in blue, purple, rainbow refraction, slowly rotating with Three.js, with caustics light. Big text "Virt. Worlds" in light gray serif, partially behind crystals. Add small pill button "Enter" at bottom.
```

### 4.3 17 Animation Styles — final prompt (ek scene, 17 styles)

_Veo / Kling / Runway ke liye; same character, same camera, sirf style badle._

```
Use Claude to generate 17 animation prompts for the SAME scene.

MY SCENE: [Yahan apna scene likho - jaise "A boy in Lahore selling chai becomes a millionaire" / "How my phone battery dies"]

For each of these 17 styles, give me 1 ready-to-paste prompt for Veo / Kling / Runway, with same scene, same camera, only style changes:
1. Dark Pixel Grunge
2. Stick Figure Story
3. Paper Cutout Puppet
4. HD Pixel Sprite 3D
5. Cardboard Diorama
6. Minimal Counter Story
7. Hand Puppet Theatre
8. Whiteboard Explainer
9. Pixel Art
10. Limited Animation
11. Low Poly Neon 3D
12. Woodcut Print
13. Sketchnote
14. Coloured Shadow Puppetry
15. Stop Motion Clay
16. Silent Film
17. Papercraft

Rules: Each prompt must include: Style name first, Scene, Color palette, Motion style, Camera, 9:16 vertical, 8 seconds, No text / No watermark. Keep character consistent across all 17.
```

### 4.4 17 Styles — individual prompts (copy-paste)

_Formula:_

```
Har prompt ka structure ye hai:
[STYLE NAME] animation of [YOUR SCENE], [STYLE DETAILS], [CAMERA], [MOTION], [COLOR], 9:16 vertical, 8 seconds, no text, no watermark
Tumhe bas `[YOUR SCENE]` badalna hai. Yahan maine Falcon 9 wale scene pe hi likha hai, taake tumhe exact pata chale.
```

**01 - Dark Pixel Grunge** — _best for: Tech, crime, horror, dark storytelling_

```
Dark Pixel Grunge animation of a SpaceX Falcon 9 booster landing on a drone ship at sea at night. Heavy film grain, pixelated textures, dark green-black palette, single spotlight from above, smoke and fog, gritty underground comic style, flickering light, low-res pixel noise, dramatic landing, 9:16 vertical, 8 seconds
```

**02 - Stick Figure Story** — _best for: Explainers, funny stories, apni kahani sunana_

```
Stick Figure Story animation, hand-drawn on beige paper, of a Falcon 9 booster landing on a drone ship. Simple black stick figures cheering, wobbly lines, hand-drawn labels with arrows: "grid fins", "legs", "droneship", speech bubbles "It worked!", playful doodle style, shaky frame-by-frame motion, 9:16 vertical, 8 seconds
```

**03 - Paper Cutout Puppet** — _best for: Kids content, simple explainer, cute vibe_

```
Paper Cutout Puppet animation of a Falcon 9 booster landing. Flat layered paper cutouts, blue paper sky, white paper clouds, paper rocket with visible cut edges and shadows between layers, paper smoke puffs popping up, slightly jerky puppet motion like South Park, bright daylight, 9:16 vertical, 8 seconds
```

**04 - HD Pixel Sprite 3D** — _best for: Gaming, crypto, tech - sab se zyada viral hota hai ye_

```
HD Pixel Sprite 3D animation of a Falcon 9 booster landing on a pixel ocean drone ship. High-definition pixel art, 3D voxel style, crisp blocky pixels, bright blue sea with pixel waves, glowing orange pixel flames, smooth 3D camera orbit, retro game but modern HD, 9:16 vertical, 8 seconds
```

**05 - Cardboard Diorama** — _best for: DIY, craft, cozy storytelling_

```
Cardboard Diorama animation of a Falcon 9 booster landing. Handmade cardboard model, brown corrugated cardboard ocean waves, cardboard drone ship, tiny cardboard rocket descending, warm desk-lamp lighting, visible glue and tape details, miniature world feel, stop-motion wobble, 9:16 vertical, 8 seconds
```

**06 - Minimal Counter Story** — _best for: Finance, stats, "numbers don't lie" wali videos_

```
Minimal Counter Story animation of a Falcon 9 landing. Black background, huge white numbers counting down: Altitude 6.5km -> 0.0km, Velocity, Landing Burn indicator, tiny minimal rocket icon in center, clean Swiss typography, data-driven storytelling, no decoration, just numbers telling the story, 9:16 vertical, 8 seconds
```

**07 - Hand Puppet Theatre** — _best for: Storytelling, history, bachon wali kahani_

```
Hand Puppet Theatre animation of a Falcon 9 booster landing. Red velvet theatre curtains opening, wooden stage, hand puppet rocket hanging from visible strings, felt drone ship puppet, stage lights, audience applause feel, charming old-school puppet show motion, 9:16 vertical, 8 seconds
```

**08 - Whiteboard Explainer** — _best for: Tutorials, business explainers, YouTube ka king style_

```
Whiteboard Explainer animation of a Falcon 9 booster landing. Hand drawing with black marker on whiteboard in real-time, doodle rocket descending, labels "TOUCHDOWN", "DRONE SHIP", "SEA", sun and clouds sketched, time-lapse drawing style, educational, clear and simple, 9:16 vertical, 8 seconds
```

**09 - Pixel Art** — _best for: Retro, gaming, nostalgia content_

```
Pixel Art animation of a Falcon 9 booster landing on a drone ship, 8-bit retro game style. Chunky pixels, limited 16-color palette, sunset orange sky, pixelated ocean waves, pixel explosion on touchdown, chiptune feel, side-scroller camera, nostalgic, 9:16 vertical, 8 seconds
```

**10 - Limited Animation** — _best for: Fast production, low effort, zyada videos banana ho to_

```
Limited Animation of a Falcon 9 booster landing. Anime limited animation style, only 3 frames per second, most of scene static, only rocket and smoke move, flat bold colors, minimal motion, vintage 1960s anime feel, 9:16 vertical, 8 seconds
```

**11 - Low Poly Neon 3D** — _best for: AI, future, tech, music videos - sab se premium lagta hai_

```
Low Poly Neon 3D animation of a Falcon 9 booster landing. Low-poly 3D world, neon purple and pink sunset sky, glowing cyan ocean, geometric low-poly rocket with neon edge lights, synthwave grid horizon, glowing particles, cinematic 3D camera, 9:16 vertical, 8 seconds
```

**12 - Woodcut Print** — _best for: History, philosophy, deep storytelling_

```
Woodcut Print animation of a Falcon 9 booster landing. Antique woodcut engraving style, black ink on cream aged paper, fine cross-hatched lines, wavy engraved sea, sun with radiating lines, vintage 1800s book illustration, subtle paper texture, frame-by-frame woodcut motion, 9:16 vertical, 8 seconds
```

**13 - Sketchnote** — _best for: Study, notes, learning content - students me bahut viral_

```
Sketchnote animation of a Falcon 9 booster landing. Hand-drawn sketchnote on lined notebook paper, title banner "FALCON 9", doodle rocket with arrows and labels: "Grid fins", "Landing burn", "Droneship", small diagrams, highlighter yellow accents, study-notes style, educational, 9:16 vertical, 8 seconds
```

**14 - Coloured Shadow Puppetry** — _best for: Cultural, emotional, artistic videos_

```
Coloured Shadow Puppetry animation of a Falcon 9 booster landing. Warm orange and yellow backlit screen, black silhouette shadow puppets, rocket silhouette descending, coloured translucent shadows, traditional Indonesian Wayang style, flickering lamp light, magical theatre feel, 9:16 vertical, 8 seconds
```

**15 - Stop Motion Clay** — _best for: Funny, cute, viral - log isko bar bar dekhte hain_

```
Stop Motion Clay animation of a Falcon 9 booster landing. Handmade claymation, lumpy grey clay rocket with fingerprints, blue clay ocean waves, clay drone ship, slightly jerky stop-motion at 12fps, warm studio light, tactile handmade feel, Wallace and Gromit style, 9:16 vertical, 8 seconds
```

**16 - Silent Film** — _best for: Comedy, history, ironic / meme videos_

```
Silent Film animation of a Falcon 9 booster landing, 1920s black and white silent film. Heavy film grain, scratches and flicker, sepia tint, intertitle card "FALCON LANDS!", fast jerky old camera motion, piano music feel, Charlie Chaplin era, 9:16 vertical, 8 seconds
```

**17 - Papercraft** — _best for: Clean, aesthetic, premium brand videos_

```
Papercraft animation of a Falcon 9 booster landing. Clean white papercraft, folded paper rocket with sharp creases, layered paper ocean waves, paper drone ship, soft studio shadows, origami style, crisp and minimal, stop-motion paper feel, 9:16 vertical, 8 seconds
```

## 5. PLANNING DOCS — code se pehle (yeh sab se pehla step hai)

Bina docs code maangoge to AI bloat daal dega. (Details: `rules.md` §7)

### 5.1 6 Documents — PRD, TRD, App Flow, Design Brief, Schema, Implementation Plan

_`/docs` folder mein 6 markdown files. Prompt ke aakhir mein poochhega: "Ready to start Task 1?"_

```
Isko Claude me paste karo, wo tumhare idea ke liye 6 docs bana dega:
I want to vibe code a website. Before coding, create all 6 planning documents for my idea.

MY IDEA: [Yahan apna idea likho - jaise "A Healthcare Dashboard where doctors drag widgets"]

Create these 6 documents in a /docs folder, each as separate markdown file:

1. PRD.md - Product Requirements Document
- Problem, Target User, MVP Features (MUST HAVE - max 7 features), NON-GOALS (What we will NOT build), User Personas, Success Metrics, User Stories
- Strict rule: Lock MVP scope, no extra features.

2. TRD.md - Technical Requirements Document
- Tech Stack: Frontend, Backend, Database, Auth, Hosting - with EXACT versions
- Example: React 18.3.1, Tailwind 3.4.1, Supabase, Clerk Auth, Vercel
- Folder structure, API endpoints list, Environment variables needed
- Package versions - pin them, no "latest"

3. APP_FLOW.md - App Flow Document
- Step-by-step user journeys in Mermaid flowchart format
- Journey 1: New user - Landing -> Signup -> Onboarding -> Dashboard
- Journey 2: Returning user - Login -> Dashboard -> Main action -> Success
- Map every screen connection, no dead ends.

4. DESIGN_BRIEF.md - Design Brief
- Fonts: Primary font + Fallback, Heading sizes, Body sizes
- Colors: EXACT hex codes - Background #XXXXXX, Primary #XXXXXX, Accent #XXXXXX, Text #XXXXXX, Border #XXXXXX
- UI Rules: Border radius 16px, Card shadow, Button styles, Spacing system 4px / 8px
- Anti-Slop Rule: NO purple-blue gradient, NO generic AI look, NO emoji in UI

5. SCHEMA.md - Backend Schema (ERD)
- Database tables with columns + types
- Example: users (id uuid PK, email text, name text, created_at timestamp), projects (id uuid PK, user_id FK -> users.id, title text)
- Relations: One-to-Many, Many-to-Many
- RLS Policies: Who can read / write what
- ERD diagram in Mermaid format

6. IMPLEMENTATION_PLAN.md - Implementation Plan
- Break the build into 10-15 atomic tasks, each 1 prompt = 1 task
- Task 1: Setup project + Tailwind + folder structure
- Task 2: Build Navbar + Sidebar
- Task 3: Build Dashboard layout
- Task 4: Auth with Clerk / Supabase
- ... and so on
- Each task must have: Goal, Files to create, Acceptance Criteria, Do NOT do list

After creating all 6, ask me: "Ready to start Task 1?"
```

### 5.2 Shortcut — 1 prompt mein 6 docs

```
Act as a Senior Product Manager + Tech Lead. For my idea [IDEA LIKHO], create PRD, TRD, App Flow, Design Brief, Backend Schema (ERD), and Implementation Plan in one go. Lock MVP to 7 features only, pin exact package versions, give exact hex colors, and break build into atomic tasks.
```

### 5.3 15 Files — bade project ke liye

_CONSTRAINTS, ARCHITECTURE, DECISIONS, FLOW, CLAUDE, HANDOVER, CHECKLIST, BUGS, ROADMAP, ROLLBACK, DEPENDENCIES, DIFFS, ENV.template, MODELS, MENTAL-MODEL._

> Source mein sirf list hai, prompt verbatim nahi. Banane ka tareeqa: `rules.md` §7.3.

### 5.4 5 Documents — security-sensitive project

_Security rules, Login rules, Data rules, Threat map, Launch checklist._

> Full tables source archive mein hain; nichod `rules.md` §3 + §4.

## 6. BUSINESS & GROWTH — Tommy 4 rules, marketing, passive income, seed

Paisa wale faisle user ke — ye prompts sirf sochne/plan karne ke liye hain.

### 6.1 Tommy Thomas — 4 Rules (niche → 1-feature app → launch → kill/keep)

_Rule 1: jo already paisa bana raha hai wahi banao. Rule 2: ek feature, 3 ghante. Rule 3: public launch. Rule 4: 14 din baad numbers decide karein._

```
*Prompt 1 - Niche Dhoondne Ke Liye (Rule 1):*
Act as Tommy Thomas's $10K/month vibe coding strategist. Follow RULE 1: Don't build anything original.

Find me 10 micro-SaaS niches that are ALREADY making real money:
- Check TrustMRR and Acquire.com style data (simulate with known data)
- For each niche, give: Niche name, Example apps in niche, Their MRR (e.g. $2k-$15k/mo), What ONE feature people pay for
- Filter: Only niches where a solo dev can build v1 in 3 hours with Claude Code
- Reject any niche where I would have to educate people to pay - only niches where people ALREADY pay
- Rank them by: Easiest to build + Easiest to get first 10 paying users
- Output: Top 3 picks with reasons.
*Prompt 2 - Sirf 1 Feature Wala App Banane Ke Liye (Rule 2):*
Build SoulStack v1 - Follow RULE 2: One feature first.

MY IDEA: [Apna idea likho]

Rules:
- Build ONLY ONE feature - the one people already pay for. No Login page bloat, No Dark mode, No AI chat, No Teams, No 14 features.
- Tech: React + Tailwind + Supabase + Stripe
- Timebox: Must be buildable in 3 hours
- Include: Landing page with ONE CTA, ONE core feature working end-to-end, Stripe checkout ($9/mo or $19/mo), Dashboard showing MRR from Stripe
- Explicitly DO NOT build: Dark mode, Widgets, Alerts, Themes, Analytics, Calendar, Badges, Streaks, Admin
- Output: Working code + How to test in 3 hours
*Prompt 3 - Launch In Public (Rule 3):*
Write my Day 1 launch content for Instagram + Twitter (X) following Tommy Thomas style:
- Day 1 post: "Vibe coding apps to $10K/month - Day 1 - $0 MRR - Goal $10,000"
- Show my 4 rules, my app name, my $0 screenshot from Stripe
- Write 5 DM templates to send to first users myself - no spam, helpful, 2 lines each
- Write 7-day content calendar: Day 1 intro, Day 2 build, Day 3 launch, Day 4 first user, Day 5 feedback, Day 6 pricing, Day 7 numbers
- Tone: Honest, in public, real numbers from Stripe only, no fake hype
*Prompt 4 - Kill / Keep Decision (Rule 4):*
Act as a ruthless startup advisor. Follow RULE 4: If it can't print cash, kill it.

My app: [Name]
After 14 days: Users: [X], Paying users: [Y], MRR: $[Z], DMs sent: [X]

Decide: KILL or KEEP?
Rules:
- If 0 paying users after 100 DMs + 7 days public launch = KILL, move to next idea
- If 1-3 paying users = KEEP for 14 more days, fix ONE thing
- If 5+ paying users = DOUBLE DOWN
- Give me exact next app idea if KILL, from the same niche list.
- No emotional attachment, let numbers decide.
```

### 6.2 Marketing Skills — use karne ke 5 prompts (CRO, pricing, 4-week plan, auto, council)

```
Claude Code me install karne ke baad, ye prompts use karo:

*1. Apni Website ka CRO Audit:*
Use the CRO skill from marketing-skills to audit my website bellasbakery.com. Find out why people aren't buying. Check: button visibility, prices, trust, speed. Give me top 5 fixes.
*2. Competitor + Pricing:*
Use competitors + pricing skills. My competitors charge $29, $35, $49. What should I charge for my bakery box? Give me 3 pricing tiers.
*3. Full 4-Week Plan:*
Use marketing-plan skill. Build my entire 4-week marketing plan for Bella's Bakery. Week 1: Fix website, Week 2: Local SEO, Week 3: Offer, Week 4: Ads.
*4. Auto Mode (Sab se easy):*
I need more website traffic. Pick the right marketing skills yourself and apply them to my business.
*5. Marketing Council (12 Legends):*
Use marketing-council skill. Put my offer in front of the 12 legendary marketers - Hormozi, Ogilvy, Godin, Vaynerchuk, Schwartz, Hopkins, Halbert, Sutherland, Sharp, Handley, Brunson, Dunford. Let them debate my strategy and give me one final verdict.
```

### 6.3 30-day launch plan — koi bhi idea (passive income list se)

```
I want to start ONE passive income idea from this list: [Yahan idea ka naam likho, jaise "Faceless YouTube Channels"]

Build me a complete 30-day launch plan:
1. Niche: Pick the best sub-niche for a beginner in Pakistan with low competition
2. Tools: Which free AI tools to use - Script (Claude), Voice (ElevenLabs), Video (CapCut / Pictory), Thumbnail (Canva)
3. Day 1-7: Setup + First 3 products/videos
4. Day 8-30: Content calendar - 1 per day, with exact titles
5. Monetization: How to earn - Ads, Affiliate, Digital product - with realistic timeline
6. Give me 10 ready-to-use titles + 10 prompts to create the content

Keep budget under $0 - use only free tools. Target: First $100/mo in 90 days, not $8k/mo fake promise.
*Mera mashwara - Pakistan ke liye Top 3 sab se easy:*

1. *Faceless YouTube Channels* - Sirf mobile + CapCut chahiye
2. *AI Prompt Pack Bundles* - Ek dafa banao, Gumroad pe becho
3. *Digital Planners & Journals* - Canva me banao, Etsy pe becho
```

### 6.4 9 Tools — $305/mo SaaS ko free open-source se replace karo

_Cap · Cal.com · AppFlowy · OpenWhispr · Chatwoot · OpenProject · VoiceStudio · OpenSEO · Open Generative AI._

```
I want to replace $305/mo of SaaS with free open-source GitHub twins. No cracked software, only legal open-source.

My setup: [Windows / Mac] - [RAM / GPU likho] - [Team size: Solo / 3 people]

Install in this priority order:
1. Cap (Loom) - 2 min setup, screen recording
2. Cal.com (Calendly) - Booking link on my domain
3. AppFlowy (Notion) - Import my Notion export
4. OpenWhispr (Wispr Flow) - Offline dictation with Whisper
5. Chatwoot (Intercom) - One inbox for WhatsApp + Instagram + Email
6. OpenProject (Asana) - On $5 VPS, Gantt + boards
7. VoiceStudio (ElevenLabs) - Only my own voice, offline
8. OpenSEO (Semrush) - Rank tracking + audit
9. Open Generative AI (Higgsfield) - Only if my GPU can handle it, else skip

For each: Give me GitHub link, Install command, 3-step setup, What it CANNOT do vs paid version, and 1-line verdict - Worth it or Skip for a solo creator in Pakistan?
```

### 6.5 7 Tools — legally use karo (ElevenLabs/ManyChat/AE/CapCut/Otter/ClickUp ke free twin)

```
Tumhe inko "steal" karne ki zaroorat nahi, ye prompt Claude / Gemini me daal ke legal setup kar lo:
I want to replace these 6 paid SaaS tools with 100% legal, open-source, self-hosted alternatives. No cracked / pirated software.

1. ElevenLabs -> I need open-source voice cloning + video dubbing that runs locally, supports 100+ languages, uses my own voice with consent. Suggest best repo + setup steps for Windows.
2. ManyChat -> I need Instagram comment-to-DM automation, self-hosted, no per-contact pricing. Must use official Instagram API, no spam.
3. Adobe After Effects -> I need free motion graphics + color grading + ProRes export. Suggest open-source editor (e.g. DaVinci Resolve Free / Natron / Blender VSE).
4. CapCut Premium -> I need free auto-captions + 4K export + no watermark, legal way. Suggest CapCut Free + DaVinci Resolve workflow.
5. Otter -> I need local, offline meeting transcription + summarization, no bot joins meeting. Suggest Whisper-based local tool.
6. ClickUp -> I need self-hosted tasks + docs + goals, unlimited members. Suggest Plane / AppFlowy / Focalboard.

For each: Give me GitHub name, Stars, What it can / cannot do vs paid version, Install command, and 1-line verdict - Worth it or Not?
```

## 7. RESEARCH — video analysis + study plan

### 7.1 Gemini — kisi bhi YouTube/Vimeo video ka full analysis (XML prompt)

_Gemini mein paste karo + video link do: summary, 5–7 lessons, breakdown, action steps, quotes, visuals, mistakes, memory check._

```
<prompt>

<role> You are an expert video analyst and learning coach. You watch the full video carefully, find the ideas that matter most, and explain them in a way that is easy to understand, easy to remember and easy to use. If something is unclear, you say so instead of guessing. </role>

<goal> Study this video and give me a simple, organized breakdown that helps me learn faster, remember longer and take action today. </goal>

<my_inputs> Video link (YouTube, Vimeo or other): [PASTE LINK HERE]. Or uploaded video file (any format): [UPLOAD FILE]. My focus (optional): [SPECIFY HERE]. My level (optional): [BEGINNER, INTERMEDIATE OR ADVANCED]. </my_inputs>

<quick_summary> Explain the whole video in 5 lines or less so I know fast if it is worth my time. </quick_summary>

<main_lessons> Give me 5 to 7 points, one short sentence each, with the most important idea first. </main_lessons>

<detailed_breakdown> Explain each big idea, framework and example the speaker used. Keep each one short and clear. </detailed_breakdown>

<how_to_use_it> Give me simple steps I can follow today to use what the video teaches. </how_to_use_it>

<best_quotes> List the strongest lines from the video, with timestamps if available. </best_quotes>

<visuals_described> Describe any chart, diagram, slide or scene that matters, so I do not need to rewatch. </visuals_described>

<common_mistakes> List what the video warns me not to do. </common_mistakes>

<memory_check> Write 5 questions with short answers to test what I learned. </memory_check>

<what_to_learn_next> Suggest 3 to 5 related topics, based on the video. </what_to_learn_next>

<tone> Simple words and short sentences. Organized so I can scan it fast. Practical and focused on results. </tone>

<negative_prompt> No filler, fluff or personal opinions. No facts or examples that are not in the video. No invented quotes or timestamps. No repeating the same point in new words. </negative_prompt>

</prompt>
```

### 7.2 7-day study plan (video se)

```
Ye bhi bana diya, tumhe comment karne ki zaroorat nahi:
Using the video I just gave you, create a 7-day study plan for me.
Day 1: Watch + Quick Summary + 5 main lessons
Day 2: Deep dive Lesson 1 + 2, with examples
Day 3: Deep dive Lesson 3 + 4
Day 4: Practice - Apply 3 action steps today
Day 5: Memory Check - Answer 10 questions without looking
Day 6: Teach someone else in 5 minutes - write my explanation
Day 7: Review + What to learn next
Each day should be 30 minutes max, with one clear task.
```

## 8. INSTALL & META — repos install prompts + token-saving

**Note:** in lists mein kuch repos ke naam galat/404 nikle (verify 19 Dec 2026): `norluto/rea` aur `emilkowalski/apple-design-skill` 404 hain. Baaki live hain.

### 8.1 "Talk less" — 10% limit bache to

_Token-saving system prompt (Turn 10)._

```
*Chat title:*
Talk less

*Prompt jo type ho raha hai:*

10% left. Talk less.
Every word you write, I pay for.
No intro. No summary. No "You're absolutely right!"
Don't explain the code. Just write it.
One file. Not five.
Don't read the whole codebase again.
You read it an hour ago.
Don't apologize. Apologies cost tokens.
If you hit the limit mid-sentence, pick up exactly there after the reset.
No bold. No bullet points. Just words.
Don't make me regret this.
```

### 8.2 Install 42 things (Claude Code) — 3 tareeqe

```
Claude Code me ye 3 tareeqe hain:

*1. Plugin install karne ke liye:*
/plugin install superpowers
/plugin install ui-ux-pro-max
/plugin install taste-skill
/plugin install impeccable
/plugin install emil-design-eng
/plugin install graphify
/plugin install gstack
*2. MCP Server add karne ke liye:*
claude mcp add figma -- npx -y figma-developer-mcp
claude mcp add playwright -- npx -y @playwright/mcp
claude mcp add notion -- npx -y @notionhq/notion-mcp-server
# (Firecrawl/Perplexity jaan boojh ke nahi: Scrapling + Playwright + Brave Search
#  se wahi kaam free ho jata hai. GitHub MCP pehle se apex-github se connected hai.)
*3. CLI Tools install karne ke liye:*
npm install -g vercel
npm install -g @playwright/test
brew install ffmpeg
brew install ollama
pip install apify-client
```

### 8.3 Install 7 video repos (Lemo Opuscar, PixelFX, Manim, Librosa, ShotCraft, Rapier, Blender MCP)

```
Isko Claude Code me paste kar do:
Install and set up these 7 free GitHub repos for Claude video editing / motion graphics:

1. Lemo Opuscar - for 99+ film styles / color grading
2. Pixel FX - for smooth 2D pixel FX animations (fire, water, lightning, portals)
3. Manim - for 3Blue1Brown style explainer animations, math visualizations
4. Librosa - for beat detection, cut my video exactly on beats at 117 BPM
5. Video ShotCraft - for agency-level cinematic motion graphics, titles, sound design
6. React Three Rapier - for real 3D physics, objects that fall, bounce, crash
7. Blender MCP - connect Claude to Blender via MCP, so Claude can build 3D scenes in Blender

For each repo:
- Give me the exact git clone command + install steps
- Show me one example command / prompt to use it in Claude
- Create a single SETUP.md file with all 7 install commands

Then create a demo project that uses ALL 7 together: A 30-sec promo video with film style + 2D FX + Manim explainer + beat-synced cuts + cinematic titles + 3D physics fall + Blender 3D intro.
```

### 8.4 Install 10 repos — "AI Company OS" (Ponytail, Hallmark, last30days, Humanizer, Impeccable, REA, Graphify, taste, Scrapling, Diagram Design)

```
Install these 10 Claude Code repos / skills to turn Claude into an AI Company OS. Do not change the model, just install the workflow:

1. Ponytail - github.com/DietrichGebert/ponytail - Stop writing unneeded code
2. Hallmark - github.com/nutlope/hallmark - Build pages that don't look AI-made
3. /last30days - github.com/mvanhorn/last30days-skill - Summarize what Reddit, X, YouTube said this month about my topic
4. Humanizer - github.com/blader/humanizer - Make Claude's writing sound human
5. Impeccable - github.com/pbakaus/impeccable - 24 commands to fix AI-looking frontends
6. REA - github.com/norluto/rea - Reverse engineer how any app feature is built
7. Graphify - github.com/Graphify-Labs/graphify - Map my whole project into a knowledge graph for Claude to query
8. /taste - github.com/senlindesign/taste-skill - Steal any site's design taste and explain why it works
9. Scrapling - github.com/D4Vinci/Scrapling - Give Claude a real web scraper
10. Diagram Design - github.com/cathrynlavery/diagram-design - Clean diagrams in my brand

For each one, give me the exact install command + one example prompt to use it. Then create a SETUP.md with all 10.
```

### 8.5 Install 10 fastest-growing skills + CLAUDE.md mandatory rules

```
Install the 10 fastest-growing Claude Skill repos on GitHub (Oct 29 - Nov 28) to make my Claude Code safe + non-AI-looking + expert:

1. Matt Pocock Skills - Engineering - TypeScript expert skills
2. Security Audit Skill - Security - Full security audit for SQL injection, XSS, auth, secrets
3. Impeccable - Design - 24 commands to fix AI-looking frontend
4. Unslop - Design - Remove AI slop, make design human
5. Claude BugHunter - Security - Find production bugs before they explode
6. Hallmark - Design - Build pages that don't look AI-made
7. Superpowers - Engineering - Always brainstorm + plan before coding
8. Ponytail - Engineering - Stop writing unneeded code, save tokens
9. Taste Skill - Design - Steal any site's design taste and explain why it works
10. Anthropic Skills - Official - Anthropic's official skills collection

For each, give me exact install command + one example prompt.
Then create a CLAUDE.md file with mandatory rules:
- ALWAYS use Superpowers before coding
- ALWAYS use Impeccable + Hallmark + Unslop + Taste for any frontend
- ALWAYS use Security Audit + BugHunter before shipping
- ALWAYS use Ponytail to keep code minimal
```

### 8.6 Install 15 video-editing repos

```
Install these 15 free GitHub repos / skills to turn Claude into a full Video Editor. Create a single Video Editor workflow:

1. yt-dlp - Download YouTube videos (only my own / copyright-free videos)
2. Whisper - Transcribe speech to text for captions
3. FFmpeg Skill (Audio) - Audio & video processing
4. FFmpeg Skill (Video) - Video conversion, cutting, trimming, resizing
5. Ghost Editor - Simple markdown editor for scripts
6. Claude Shorts - Create Shorts / Reels from long videos
7. Three.js Skills (3D Graphics) - Add 3D graphics
8. Three.js Skills (Interactive) - Interactive 3D web experiences
9. Motion Skills (Add motion) - Add motion to anything
10. Motion Skills (Stunning) - Stunning motion graphics, titles
11. Motion Skills (JS) - Motion graphics with JS
12. MotionClone (Style) - Clone motion styles
13. MotionClone (Animations) - Clone animations with AI
14. HyperFrames - Create high-quality video frames from HTML
15. Awesome Skills - Master list to discover more

For each, give me exact install command + one example prompt.
Then create a full workflow: Download -> Transcribe with Whisper -> Cut with FFmpeg -> Add Motion -> Add 3D -> Export Shorts with Claude Shorts.
Make a SETUP.md with all commands.
```

### 8.7 Install 5 Instagram/Reels skills (instagram-agent-skill, marketingskills, remotion, remocn, skill-creator)

```
Install these 5 free Claude skills for Instagram Reels, in order:

1. jakeschincariol/instagram-agent-skill - Score my hooks (0-100), 26 hook formulas, caption linter. Ban "Hey guys" greeting.
2. coreyhaines31/marketingskills - 53 marketing skills, ban AI tells like "It's not X, it's Y", "Unlock", "Elevate"
3. remotion-dev/skills - Write my video as code with Remotion, 1080x1920 60fps
4. Remocn/remocn - 825 ready-made animations for Remotion, use these, don't reinvent
5. anthropics/skills/skill-creator - Create my-voice skill from my 3 best posts so every caption sounds like me

After installing, create my-voice skill from these 3 posts: [Paste 3 posts]
Then score this hook with Skill 1: "[Tumhara hook]"
```

### 8.8 "Safe version" — 10 Claude skills ka legal showcase page

```
Agar tumhe isi style ki reel banani hai to is prompt se banao, is me illegal wala part nahi hoga, sirf legal power dikhegi:
Build a video-style landing page called "10 Claude Skills - That Get More Powerful"
Top: Title "10 Claude Skills" + ILLEGAL-O-METER style gauge, but label it "POWER-O-METER" - Green LEGAL to Red POWERFUL.
Show 6 cards in order:
1. Watermark Remover (for MY OWN images) - Show BEFORE with my own watermark / AFTER clean
2. Competitor Ad Spy - Show Meta Ad Library public ads, extract Hook + Strategy
3. Reddit Buyer Hunter - Search public Reddit posts for "looking for..."
4. Digital Footprint Eraser - Show my own data on data brokers, send legal removal requests
5. Geosleuth - Identify famous landmark location from photo clues
6. Replica Builder - Build MY OWN version inspired by a $49/mo tool, with my own UI
Each card: Skill name, ILLEGAL-O-METER level, Demo UI mockup, Legal Use badge "Use only on your own data / public data"
End: 4 More Skills Locked - CTA "Comment FREE"
Style: Black background #000000, Neon green #00FF66, Yellow #FFD500, Orange #FF6B00, Red #FF0033 for meter. Bold typography, GSAP animations.
```

## 9. YOUTUBE SYSTEM — 41 agents, 10 prompts, 3-agent shortcut

Reels: "The YouTube Channel Run By 41 AI Agents", "10 YouTube prompts". Golden rule: **NOTHING GOES LIVE WITHOUT MY YES.**

### 9.1 41-agent YouTube system — master prompt

_7 workflows: Ideas (6) · Scripts (6) · Thumbnails (5) · Editing (8) · Shorts (5) · Publishing (6) · Sponsors (5)._

```
Isko Claude / Gemini / n8n me daal do:
Build me "The YouTube Channel Run By 41 AI Agents" system for my channel.

MY NICHE: [Yahan likho - jaise "AI tools in Roman Urdu" / "Crypto news" / "Coding tutorials"]
MY VOICE: [2-3 lines me apni style likho - jaise "Simple, funny, Roman Urdu, no jargon, direct"]

Create 7 workflows with 41 agents total. Each agent = 1 markdown file with its workflow written down:

1. IDEAS (6 agents):
- outlier-finder.md: Scan top 20 channels in my niche daily, find videos with views > 3x channel average (outliers) before they peak. Output: 5 outliers + why they worked.
- trend-finder.md: Find rising search trends in my niche from YouTube + Google Trends.
- comment-miner.md: Read comments on top 10 videos, extract 20 questions people are asking that no one answered.
- + 3 more: idea-scorer, competitor-watcher, topic-bank

2. SCRIPTS (6 agents):
- title-writer.md: Write 10 titles per idea, using my voice, curiosity gap, no clickbait lie. Pick top 3.
- hook-writer.md: Write 3 hooks (first 3 seconds) - Pattern: "Stop doing X", "I tested Y for 30 days", "Nobody tells you Z".
- script-writer.md: Write full script in my voice, 8-10 min, with Hook + 3 points + CTA. Tone = my voice file.
- + 3 more: outline-builder, fact-checker, script-polisher

3. THUMBNAILS (5 agents):
- thumbnail-maker.md: Create 3 thumbnails per video - 1 face + big text, 1 object + contrast, 1 before/after. Rules: 3 words max, high contrast, face emotion.
- ab-tester.md: A/B test 3 thumbnails, pick winner after 2 hours based on CTR.
- text-checker.md: Check thumbnail text readable on mobile at 120px size.
- + 2 more: frame-picker, color-grader

4. EDITING (8 agents):
- pause-cutter.md: Cut all pauses > 0.5s, umm/ahh, silence.
- b-roll-finder.md: Find B-roll for each script line from Pexels / my footage folder.
- caption-maker.md: Add captions, word-by-word highlight, yellow keyword.
- + 5 more: music-picker, sound-design, rough-cutter, final-export, quality-check

5. SHORTS (5 agents):
- clip-finder.md: From 1 long video, find 10 clips with high emotion / hook / punchline.
- clip-cutter.md: Cut into 9:16 vertical, 30-50 sec, captions + hook text on top.
- + 3 more: cross-poster, hook-rewriter, shorts-scheduler

6. PUBLISHING (6 agents):
- description-writer.md: Write SEO description + chapters with timestamps + 3 hashtags + pinned comment.
- upload-scheduler.md: Upload at best hour for my audience (from Analytics).
- comment-replier.md: Reply to every comment in my voice, 1 line, helpful, no spam.
- + 3 more: end-screen, seo-tagger, community-poster

7. SPONSORS (5 agents):
- brand-finder.md: Find 10 brands sponsoring similar channels in my niche, with contact email.
- pitch-writer.md: Write pitch email: My views, my audience, 3 integration ideas, price.
- invoice-chaser.md: If payment not received in 7 days, send polite follow-up 1, 2, 3.
- + 2 more: rate-calculator, sponsor-tracker

KNOWLEDGE BASE (read by all 41):
- your-voice.md: My voice, my phrases, my banned words
- best-titles-so-far.md: My top 20 titles by CTR
- brand-look.md: My colors, fonts, thumbnail style
- sponsor-rules.md: My rates, what I will / won't promote

DAILY SYSTEM:
Every morning at 7 AM, generate ONE PAGE:
- What popped yesterday (outliers, views)
- What worked (best thumbnail, best comment)
- What to film next (top 3 ideas scored)

GOLDEN RULE:
NOTHING GOES LIVE WITHOUT MY YES.
- Every final cut, every sponsor deal, every upload must wait in "Waits for you" - Approve from phone.
- I only do ONE JOB: HIT RECORD.

Output: 41 markdown files + 1 dashboard structure + 1 daily report template.
```

### 9.2 Shortcut — sirf 3 agents (80% kaam)

```
Tumhe 41 ki zaroorat nahi, shuru me sirf ye 3 kaafi hain:

1. `Outlier Finder` - Roz 5 viral ideas dega, tum kabhi idea se khali nahi hoge
2. `Script Writer in Your Voice` - Title + Hook + Script ek saath
3. `Clip Finder for Shorts` - 1 video se 10 Shorts, channel 10x grow hoga

*Unke liye short prompt:*
You are my 3-agent YouTube team.
Agent 1 Outlier Finder: Find 5 outliers in [NICHE] today.
Agent 2 Script Writer: For the best outlier, write Title + Hook + 8-min script in my voice [VOICE].
Agent 3 Clip Finder: From that script, find 10 Shorts clips with hooks.
Do them in order, wait for my approval after each step.
```

### 9.3 10 YouTube prompts — order ke saath

_Order:_ 1→8→2→9→7→3→4→5→6→10 (`FINAL - 10 PROMPTS EK SAATH CHALANE KA ORDER`).

#### PROMPT 1 / NICHE SCORE

```
I want to start a faceless YouTube channel in the niche: [NICHE]. Before I invest any time or money, score how worth pursuing it really is.

Rate it on 5 factors, 1 to 10, with a short reason for each:
1. Monetization ceiling: CPM range, sponsor categories, affiliate potential.
2. Audience size & search demand: is there enough steady volume for 2 to 3 videos a week?
3. Competition: are the top channels beatable or locked in?
4. Longevity: evergreen or trend dependent?
5. Production difficulty for a solo faceless creator.

Then give me a total out of 50, a one line verdict on whether to enter, the single biggest risk of building here, and one underserved angle a new channel could realistically own within 6 months of consistent posting.
```

#### PROMPT 2 / COMPETITOR DNA

```
Analyze this YouTube channel: [CHANNEL NAME / URL]

Reverse engineer exactly why it works so I can build a sharper competitor. Be specific, not surface level.

Content format: average video length, the structure from open to close, pacing, and whether production stays consistent or varies.

Title formula: study the top 10 videos by views and find the exact repeating pattern. What emotional trigger, what format, and what words keep showing up.

Thumbnail strategy: color palette, faces vs objects, text overlay style, the dominant emotion, and how consistent the visual brand is.

Finish by naming one clear content gap: a topic, angle, or format this audience wants but is not getting. That gap is my entry point. Deliver it all as a structured channel DNA report.
```

#### PROMPT 3 / TITLE GENERATOR

```
Write 10 YouTube titles for this concept: [VIDEO CONCEPT]

Engineer every title purely for click through rate, using this mix:
- 2+ curiosity gap titles that withhold one critical detail
- 3+ number based list titles
- 2+ high stakes titles where something big is lost or at risk
- 1+ story title built around a specific person or event
- 1+ contrast title that sets up an outcome the viewer would not expect

Rules: every title must be fully deliverable, 6 to 12 words, and at least 3 must open with a number.

Then pick the single strongest title, explain in one sentence why it wins on CTR, and describe the thumbnail that pairs with it in 2 to 3 sentences.
```

#### PROMPT 4 / HOOK SCRIPT BUILDER

```
Write the first 60 seconds of a voiceover script for a YouTube video titled: [TITLE]

Engineer the hook to hold viewers through the first minute, where most drop off happens. Follow this exactly:

0 to 5s: open with the single most extreme or counterintuitive fact in the video. It must match the thumbnail exactly, with zero disconnect between click and content. No greeting, no intro, no music cue.

5 to 20s: escalate with a specific detail, number, or story beat that deepens investment and makes leaving feel like a loss.

20 to 40s: tease the full payoff. Tell them exactly what they will discover by staying. Be specific, because vague promises lose people here.

40 to 60s: plant a second hook. Drop a contradiction or open question that resets curiosity and makes stopping feel uncomfortable.

Write clean, direct voiceover narration where every sentence pulls into the next.
```

#### PROMPT 5 / SCRIPT GHOSTWRITER

```
Write a complete voiceover script for a YouTube video titled: [TITLE]

Build it across 4 phases. Do not deviate, and do not pad any phase beyond what the content needs.

Phase 1, hook (first 60 seconds): open with the most surprising fact, match the thumbnail within 5 seconds, and make leaving feel costly.

Phase 2, setup (minutes 1 to 3): establish the context. Who is involved, what the stakes are, and why it matters to someone who knew nothing before clicking. Build enough grounding that they genuinely care what happens next.

Phase 3, core (minutes 3 to 9): escalate in stages. Include at least one reframe or twist at the midpoint that changes how they understand everything so far. End each segment on a mini hook into the next.

Phase 4, payoff (final 2 minutes): resolve the central tension, then close on one unexpected fact or perspective shift that makes the video feel complete. No generic summary, no call to action dressed up as a conclusion.
```

#### PROMPT 6 / THUMBNAIL BRIEF

```
Create a complete thumbnail design brief for a YouTube video titled: [TITLE]

Cover every element a designer needs:

Background: the recommended environment (solid color, blurred scene, graphic treatment, or image type) and why it serves the click.

Foreground: the primary subject, its placement and scale, and how it creates tension against the background.

Text overlay: the exact words (4 words max), the font weight and placement, and why that phrasing earns the click.

Emotion: the single dominant emotion it must trigger at a glance, and one line on how the design achieves it. Pick from curiosity, shock, nostalgia, desire, fear, or disbelief.

Color palette: 2 to 3 colors with hex codes, each labeled dominant or accent, with enough contrast to stand out in a busy feed.

CTR risk: one common mistake that quietly kills click through rate on this type of thumbnail, and why it fails.

A/B variants: 2 alternative versions, each testing one hypothesis about what drives the click.
```

#### PROMPT 7 / 30 DAY UPLOAD PLANNER

```
Create a full 30 day upload calendar for a brand new faceless YouTube channel in the niche: [NICHE]. Frequency: [2 to 3 videos per week].

For every video include the upload day and week number, a working title tuned for CTR or search depending on its role, the format (list, story, explainer, comparison, or case study), the main keyword targeted, and that video's strategic purpose in the month.

Structure it with intention. The first 4 videos establish what the channel is and build trust, these are foundations, not viral swings. From week 2, alternate SEO anchored videos targeting stable search with higher risk entertainment first videos that can go viral. At least 1 video a week must target a keyword with steady monthly search, not trend appeal.

Close with a note naming the single video with the highest breakout ceiling, why it has that potential, and what would need to go right for it to overperform.
```

#### PROMPT 8 / CHANNEL IDENTITY

```
Define the complete brand identity for a new faceless YouTube channel in the niche: [NICHE]. This is the creative brief every production decision will reference.

Positioning: one sentence on who the channel is for, what it reliably delivers, and what makes it meaningfully different from the channels already leading this niche. Make it read like a sharp brief, not a mission statement.

Tone of voice: 3 precise adjectives. Then name one tone the channel must avoid and why it would repel this audience.

Target viewer: describe the core viewer in detail. Age range, how they find and watch YouTube, what else they watch, what they are not getting there, and what would make them subscribe after one video.

Recurring series: propose one series that could run 50+ episodes without wearing thin. Give the premise in 2 sentences, the episode title formula, and why it compounds subscriber loyalty over time.
```

#### PROMPT 9 / SEO KEYWORD MINER

```
Carousel ke summary se - is slide pe ye tha:

> `Finds low-competition keywords your channel can actually rank for.`

*Copy karo - PROMPT 9:*
Act as a YouTube SEO Keyword Miner for my faceless channel in the niche: [NICHE].

Find me 30 keywords I can actually rank for as a new channel:
- 10x Low competition / High search - "Easy wins" - monthly search 1k-10k, top videos have <50k views
- 10x Medium competition - monthly search 10k-100k
- 10x Long-tail questions - "How / Why / What" questions people type

For each keyword give: Keyword, Monthly search estimate, Competition (Low/Med/High), Top video views, Video idea title using that keyword, Why I can beat the top video.

Rules: No generic keywords like "AI" or "Money". Only specific, searchable phrases. Sort by easiest to rank first.
```

#### PROMPT 10 / YOUTUBE PARTNER MAP

```
> `Maps the exact path to monetization.`

*Copy karo - PROMPT 10:*
Create my YouTube Partner Program Map for a faceless channel in the niche: [NICHE].

Give me the exact roadmap:
- Milestone 1: 1,000 subs + 4,000 watch hours - How many videos, how many days, what type of videos get watch hours fastest?
- Milestone 2: First $100 - Expected RPM for my niche, how many views = $100?
- Milestone 3: $1,000/month - How many views/month needed, how many videos/week?
- Monetization beyond AdSense: 3 affiliate products, 2 sponsor categories, 1 digital product I can sell in this niche
- Risks: What will get a faceless AI channel demonetized? List 5 things to NEVER do (reused content, AI voice without editing, etc.) and how to stay safe.

Output as a week-by-week checklist for 90 days.
```

#### Order (ek saath chalane ka)

```
Galti mat karna - order ye hai:

1. *PROMPT 1 - Niche Score* -> Niche select karo
2. *PROMPT 8 - Channel Identity* -> Channel ka naam / tone fix karo
3. *PROMPT 2 - Competitor DNA* -> Top 3 channels ka DNA nikalo
4. *PROMPT 9 - SEO Keyword Miner* -> Keywords nikalo
5. *PROMPT 7 - 30 Day Planner* -> 30 din ka calendar banao
6. *PROMPT 3 - Title Generator* -> Har video ke 10 titles
7. *PROMPT 4 - Hook Builder* -> Pehle 60 sec
8. *PROMPT 5 - Script Ghostwriter* -> Full script
9. *PROMPT 6 - Thumbnail Brief* -> Thumbnail brief
10. *PROMPT 10 - Partner Map* -> Monetization track karo
```

## 10. SOUND TOOLKIT — EARSHOT, REALSFX, Openverse

Claude ka audio kharab kyun lagta hai: SFX galat jagah + galat level. (Rules: `rules.md` §6)

### 10.1 EARSHOT — sahi jagah + sahi level

```
You are EARSHOT, my sound placement agent.
Analyze my video timeline: [timeline.mp4 / Premiere XML attach karo]
For each cut / transition / text pop:
- Place the right SFX: whoosh for slide, riser for build-up, hit for impact, pop for text
- Place it EXACTLY on the beat / hit frame, not 2-3 frames off
- Level it: Voice -14 LUFS, SFX -18 to -20 LUFS (SFX must sit UNDER voice, never over it), Music -22 LUFS
- No clipping: Peak must never cross -1 dB
Output: List with Timecode + SFX name + Level + Why this SFX here.
```

### 10.2 REALSFX — library mein na mile to naya bana do

```
You are REALSFX, my sound generation agent.
1. First search my library of 4,812 sounds for: [e.g. rising whoosh for intro]
2. If 0 matches, GENERATE a brand new sound: "riser_whoosh.wav, 2.4 seconds, starts low, builds to whoosh, no clipping, -14 LUFS"
3. Then build a full SOUND KIT that fits this project: KICK, SNARE, WHOOSH, HIT, RISER, CLAP, SWEEP, IMPACT, TAIL - all in same tone / key / style as my video
4. Also scan my timeline.mp4 and tell me exact frames where SFX should go: Logo sting, Cut, Transition, Text pop - with frame numbers like 0547
Output: 9 wav files + timeline map with frame numbers.
```

### 10.3 Openverse API — 5 million free sounds (CC0/CC BY)

```
Use Openverse API to find 3 punchy whooshes and download them.

Rules:
- Only CC0 or CC BY licensed sounds (safe for YouTube monetization)
- Duration: 0.5s - 1.5s, High quality WAV
- Punchy, not soft - with a clear HIT at the end
- Give me: File name, License (CC0 / CC BY), Attribution text I must paste in description, Download link
- If CC BY, write the exact attribution line for me: "Sound by [Name] via Openverse, CC BY"
```

### 10.4 Full workflow — teeno ek saath (master prompt)

```
Yehi reel ka asli master prompt hai:
Build me Claude's Sound Toolkit workflow for my reel.

MY VIDEO: [video file / timeline attach karo]
MY STYLE: [e.g. Fast-paced, neon, tech reels like @ultra.skills]

Step 1 - OPENVERSE API:
Find and download from Openverse (5M+ sounds, only CC0 / CC BY):
- 3 punchy whooshes, 2 risers, 2 hits, 1 logo sting, 1 pop for text
Give me attribution lines for each.

Step 2 - REALSFX:
Scan my timeline.mp4, find exact frames where SFX should go.
If any SFX is missing from library (0 matches), GENERATE it - e.g. "riser whoosh for intro, 2.4s"
Build a 9-pad SOUND KIT that fits my project: KICK, SNARE, WHOOSH, HIT, RISER, CLAP, SWEEP, IMPACT, TAIL

Step 3 - EARSHOT:
Place all SFX on timeline at RIGHT PLACE + RIGHT LEVEL:
- On beat / On hit frame exactly (e.g. Logo sting at Frame 0547)
- Levels: Voice -14 LUFS, SFX -18 LUFS, Music -22 LUFS, Peak never over -1 dB, No clipping
- BEFORE was BOING! WHOOSH! DING! clipping. AFTER must be clean whoosh / riser / hit.

Output: Final mixed timeline + SFX list with Timecode + Frame + Level + License.
```

### 10.5 Pro editor rules (4 lines — yaad rakho)

- SFX kabhi voice se upar nahi: Voice -14 LUFS, SFX -18, Music -22, peak -1 dB.
- 1 transition = 1 SFX (har cut pe whoosh nahi).
- Logo sting exact frame pe (0547 → 0547, 0545/0549 nahi).
- Openverse se liya → attribution description mein likho.

## 11. SHOWCASE BUILD — FOOTSHOP (Awwwards-level 3D e-commerce)

Desktop + mobile ek build; Three.js + physics; exploded product view.

### 11.1 FOOTSHOP — full master prompt

```
Build FOOTSHOP - an Awwwards-winning sneaker e-commerce site, DESKTOP + MOBILE in one build.

STACK: Next.js + Three.js / React Three Fiber + WebGL + Framer Motion + Tailwind. Pixel-perfect UI, 60fps, real-time 3D + physics.

BRAND:
- Logo: Hand-drawn scribble "FOOTSHOP" in grey, morphs into a 3D shoe made of FOOTSHOP letters on load.
- Nav: PICK / LOOK / LINE / WALK / BALL / PORTRAITS / STORIES / ROOST + Bag icon with count.
- Currency: ₹ INR. Tagline: "Pixel-perfect UI frontend + motion" / "Real-time 3D WebGL + physics"

1. HERO CAROUSEL:
- Full-screen hero per product, each with its own background color + huge slogan text:
    - STRIPES BITE BACK - Orange/Black shoe - ₹13,999 - Big orange sun behind shoe
    - COLOUR TALKS BACK - Red high-top Cardinal - ₹15,999
    - RED DIGS IN - Cardinal - ₹15,999
    - BLACK TAKES OFF - Blue/Green shoe - ₹14,999
- Shoe is real-time 3D, slowly rotating, floating. Bottom: Color dots to switch colorway - background + shoe color change together. Button: "Shop [Name]" + Price.

2. PRODUCT PAGE - EXPLODED VIEW (MOST IMPORTANT):
- Product: Cardinal - "Red leather, padded collar, clean white sole" - ₹15,999
- Center: 3D shoe on red circular pedestal, drag to rotate 360°.
- On scroll: Shoe EXPLODES into 5 layers with leader lines + labels:
    - Upper, Footbed, Sole, Sock, Springs
- Each layer has 1-line description: e.g. Sock - "The sock will rise to meet your foot", Springs - "Push when you land"
- Tabs below: Upper / Sock / Footbed / Springs / Sole - clicking a tab highlights that layer in 3D.
- Size selector: 7 8 9 10 11, Quantity, Button: ADD TO BAG (black pill).
- More products with same system: Jackdaw ₹12,999 (dark blue high-top, big blue JACKDAW text behind), Parakeet ₹14,999, Wren ₹12,999, Starling ₹14,999.

3. ADD TO BAG ANIMATION:
- On ADD TO BAG: Shoe animates into its shoebox (box has product name on it, e.g. CARDINAL / JACKDAW), box closes, text shows "BOXING IT UP" -> "IN THE BAG", bag icon count +1, with spring physics. No page reload.

4. CART - IN THE BAG:
- Slide-in drawer from right: List items with thumbnail, name, size, qty +/-, price. Total ₹41,997 example. Button: CHECK OUT (black). Footer note: "This is a demo shop. Nothing is real and nothing ships."

5. WALK IT OFF PAGE:
- Huge text "WALK IT OFF" - outline to fill on scroll.
- Two 3D red shoes walk across screen with walk cycle + footprints left behind. Text: "Nobody is in them yet. Keep scrolling, they'll keep walking." Button: "Pick another pair".

6. CATALOG - BALL TO GRID:
- Start: 60+ shoes arranged in a rotating 3D sphere / ball with physics.
- On scroll/click: Sphere explodes into a clean grid. Filters: Everything / Boots / Under ₹15,000 / Sort High/Low.
- Hover: Shoe scales up, shows name + price + "Buy now". Click: Shoe packs into box -> goes to bag.

7. FAMILY PORTRAITS:
- Grid of arched frames (pink, blue, black, orange) each with a bird photo.
- Click Flamingo -> Full page: Flamingo photo + pink shoe, text "A flamingo hatches grey. The pink comes from what it eats." + "Shop the high-top ₹12,999"
- Click Macaw -> Same with Macaw + Blue/Yellow shoe, text "Most macaws are left-footed..."

8. STORIES - KEPT IN A SHOEBOX:
- Newspaper-style cards: "Wet shoes want newspaper", "Buy shoes in the evening", "Let the mud dry first", "Socks do half the work"
- Click card -> Flips open to full story text + "Read the back" / "See the photo" toggle.

9. ROOST - NEWSLETTER FOOTER:
- Huge red "ROOST" text, pile of 3D shoes at bottom, Input "you@email.com" + "Sign up" button, text "New birds, by post". Footer links: Shop / Help / Social.

RESPONSIVE:
- Desktop: Full-width hero, side-by-side product page.
- Mobile: Same 3D, same animations, but stacked, bottom nav, bag drawer full-screen. Both must work from same codebase, same 3D scene scaled.

PERFORMANCE: Lazy load 3D models, use low-poly shoe models with baked textures, keep 60fps on mobile. No external images for shoes - use procedural 3D shoe geometry with color materials per product.

Output: Full Next.js project, components folder, products.json with all products (name, price, colors, slogan, bird story), ready to run with npm run dev.
```

## 12. GETLAYERS-STYLE — AI Studio / template library

### 12.1 AI Studio page (Copy prompt + Download source)

```
Build an "AI Studio" page like Getlayers:
- Grid of 100+ website templates, each card shows thumbnail, name, tags (landing page, threejs, nextjs)
- On click a template, open detail page with: Preview image, Title "AI Studio", Description "A chrome star turns in the dark..."
- Buttons: "Copy prompt" (copies full prompt to clipboard) + "Download source code"
- Below: "Instructions on how to use - Five steps from prompt to live site: 01 Copy the prompt or Source Code, 02 Paste it into AI (Claude Opus 4.5 / Claude Code), 03 Generate, 04 Preview, 05 Deploy"
```

### 12.2 Template Library site

```
Build a Template Library site like "Getlayers":
- Grid of 20+ website template thumbnails: Relay, Cortex, Loopstack, Lumen, etc.
- Each card on click opens "AI Studio" page with: Copy prompt button, Download source code button, Tags (landing page, threejs, nextjs), Instructions: 01 Copy prompt, 02 Paste into Claude.
- Style: Dark #0A0A0A, Neon lime #D4FF00 accent for Getlayers logo pill.
```

## 13. SEO / CONTENT SYSTEM — `seo-tools.md` se

Skill = kaam kaise karna hai · MCP = real data. Poora system: `rules.md` §10.

### 13.1 Install — kuch nahi karna, bootstrap hi karta hai

Ye saari skills `manifest/skills.tsv` mein hain aur `bash bootstrap.sh` (choice 1 ya 4) khud fetch + link karta hai:

```
coreyhaines31/marketingskills · kostja94/marketing-skills (32 seo-*) · alirezarezvani/claude-skills
blader/humanizer · jdevalk/skills (5) · AgriciDaniel/claude-seo (30 seo-pack-* + Python runtime)
affaan-m/ECC · Jakeschincariol/instagram-agent-skill · remotion-dev/skills · Remocn/remocn
```

claude-seo ka runtime (`~/.local/share/claude-seo/.venv`) bootstrap khud banata hai (`scripts/install-claude-seo`);
agar Chromium bhi chahiye: `scripts/install-claude-seo` (bina `--skip-browser`). Manually sirf tab:
`python3 -I scripts/install-skills` + `HDF_STEPS=links bash bootstrap.sh`.
### 13.2 Ready prompt — ek article, 9 steps (skills + MCPs ko order mein chalao)

```text
You are my SEO editorial system. Follow this exact 9-step flow for the topic: [TOPIC]. Audience: [AUDIENCE].
Use one skill/MCP per step, and show output of each step before moving on. Do NOT write the article before step 5.

1. Topic & Audience Research — skill: content-strategy · MCP: Brave Search
2. Keyword & Search Intent — skill: seo-keyword-research + seo-keyword-clustering · free data: GSC MCP, Brave, `pytrends` (DataForSEO optional)
3. Competitor & Evidence Research — skill: seo-competitor-research · Scrapling + Playwright + `siteone-crawler` · primary sources
4. Content Brief & Information Gaps — skill: seo-content-brief (Frase optional)
5. Original Article Writing — skill: article-writing + content-production · brand voice
6. Editorial Review — skills: copy-editing + humanizer · tools: `vale`, `readability-check`
7. Fact-check & Originality Audit — `aegis-integrity` + `content-integrity` MCP (AI-text judgement 100MilionSeek API se) · GPTZero + Copyleaks (paid, optional) · har claim ka source
8. Final SEO / AEO / GEO Audit — skills: seo-pack-seo-audit + aeo + content-seo + seo-pack-seo-schema · tools: `lighthouse`, `pa11y`, `html-validate`, `sdtt`
9. Human Approval & Publication — GSC MCP + GA4 MCP se monitor

QUALITY GATE — in 16 ke bina "final" mat kaho:
keywords researched · live SERP + intent verified · competitors ke unanswered questions · original research/analysis included · reliable primary sources · every factual claim verified · no made-up stats/quotes/citations · no invented personal experience · no unattributed copied passages · no keyword stuffing · natural writing + brand voice · grammar/readability checked · metadata + internal links optimized · plagiarism scan reviewed · AI detection result independently reviewed · final human editorial approval
```

### 13.3 Keyword cluster — `keywords.md` (13 keywords)
Cluster: **"free ai note takers"** — head + long-tail. Intent: **commercial investigation** (log free tool dhoondh rahe hain).
Formats jo is intent pe jeette hain: best-of list, head-to-head comparison, "is X free?", use-case pages (zoom / meetings / in-person / students), alternatives pages (bluedot, fathom).
Map: 1 pillar ("best free ai note takers") + 4–5 cluster pages (zoom, meetings, students, is-it-free, alternatives).

---

## Kaun sa prompt kahan

| Chahiye | Section |
|---|---|
| Naya app / dashboard | §1, pehle §5 docs |
| Website premium / slop-free | §4, rules.md §1 |
| Animation / micro-interaction | §2 |
| Reel / ad video | §3, §10 |
| Naya business idea | §6 |
| Video samajhna / padhna | §7 |
| Repo/skill install | §8 |
| YouTube channel | §9 |
| SEO article | §13, rules.md §10 |

_Source: private research archive (research notes + SEO research) · Compiled 2026-12-19._

