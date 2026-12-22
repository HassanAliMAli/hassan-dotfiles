# RULES.md — Ek Jagah, Sab Best Practices

> Ye file ek private research archive se nikale gaye rules ka nichod hai:
> design, code, security, legal, video/audio, marketing aur SEO notes.
>
> **Maqsad:** jab bhi koi kaam ho — website, app, video, content, SEO — agent pehle
> yehi file parhe aur in rules ko follow kare. Ye global rules ke saath add hoti hai
> (tareeqa §12 mein hai).
>
> **Authority:** User ki baat > project ka CLAUDE.md > ye file > skill ka SKILL.md.
> Jahan paisa/product/deploy ka faisla ho, wahan user se poochho.

---

## 0. Sab se pehle — 6 golden rules

1. **Pehle docs, phir code.** Bina plan/code likhna = AI bloat + "gaslighting". (5/6/15 files system, §7)
2. **Ek primary action per screen.** Ek button jo asal kaam karta hai; baaki outline/secondary.
3. **Reference ≠ copy.** Inspiration lo, copy mat karo; font/image license check karo.
4. **Jo verify nahi hua, likho "verify nahi hua".** Jhooti kamyabi ka dawa mana hai.
5. **Secrets code mein kabhi nahi.** `~/.config/secrets/*.key` mein; commit mein kabhi nahi.
6. **Auth khud mat banao — library use karo.** Login/OTP/reset ke 20 holes (§4) isi wajah se hote hain.

---

## 1. DESIGN — anti-slop (sab se zyada repeat hone wala topic)

### 1.1 Do slop types — pehchano aur bacho

| Type | Kya hota hai | Example |
|---|---|---|
| **Type 1 — Purple Gradient Slop** | purple-blue gradient, glow button, colored left-stripe cards, 3 feature cards in a row | "TaskFlow — Manage Projects Smarter & Faster" |
| **Type 2 — Cream + Italic Serif** | italic serif headline + cream background, "expensive" banne ki koshish | "Vesta — The Command Center for Teams" |

### 1.2 17 tells — agar ye dikhe to design vibe-coded hai

Harsh gradient · lucide icons · pure white background · rainbow coloring · drop shadows ·
3 feature cards in a row · emojis · liquid glass (bina wajah) · em-dashes · Inter/Geist/Space Grotesk ·
colored left stripe · fake testimonials · "it's not X, it's Y" · checkmark bullets · 3 pricing tiers ·
no real software demo · soft corner radius (har jagah same).

### 1.3 17 polish tips (publish se pehle)

1. Fewer alignment lines — har line ek edge se shuru ho.
2. Meta tags + preview image (OG image).
3. 24 fps ya zyada (video/animation).
4. Saare shades **ek hi hue** ke.
5. Buttons ek hi line par.
6. Eased gradients (hard stop nahi).
7. Code mein slashed zeros (`0` ≠ `O`).
8. Fade overlaps **group** ki tarah.
9. Highlights bahar nikle (selected state clear).
10. Apna design system use karo (ad-hoc colors nahi).
11. Focus ring kabhi hide na karo.
12. Kuch bhi sideways scroll na kare.
13. Thin/small text nahi (12px se kam nahi).
14. Urgency **words** mein, fake countdown mein nahi.
15. Full screens `svh` mein (mobile bar se bachne ke liye).
16. Shadows ko color tint do (grey shadow nahi).
17. Quote marks hang karo (typographic detail).

### 1.4 Apple-style 17 principles (jab "premium" chahiye)

Generous white space / 8px grid · SF Pro jaisa type · black-white-gray + **ek** accent ·
consistent corner radius · **ek** primary action · consistent alignment · real product screenshots ·
subtle springy motion (~0.3s). Motion purposeful ho; `prefers-reduced-motion` respect karo.

### 1.5 Anti-slop 5-line shortcut (prompt mein paste karo)

```
NO purple gradient, NO italic serif headline, NO cream background,
NO 3 different radii, ONE primary button only.
Use Apple-style spacing, SF Pro font, black/white/gray colors.
```

### 1.6 10 UI/UX tips (e-commerce/app flows)

Sticky action bar (buy button pinned) · one primary button · total price upfront ·
live preview · forgiving search (Fuse.js, threshold 0.4) · icons need labels (`aria-label`) ·
inline validation (on blur) · address autocomplete (`autocomplete="street-address"`) ·
smart defaults (prefilled country/qty) · recently viewed (localStorage).

### 1.7 Motion — "design sasta nahi, move sasta lagta hai"

- Har cheez animate mat karo; sirf jahan **meaning** ho (state change, cause→effect).
- 60fps target; mobile pe test karo (flagship 60fps ≠ cheap phone 13fps).
- Springs: stiffness ~300, damping ~20–30.
- Micro-interaction timings: theme wipe 0.6s clip-path, progress fill 220ms, particles 360ms, hold-to-confirm 1.2s, delete collapse 400ms.
- Reduced-motion users ke liye fallback.

---

## 2. CODE — likhne ke rules

- **Plan pehle** (non-trivial kaam): brainstorm → plan → execute. Bina plan code nahi.
- **Sirf zaroori code** — faltu abstraction, extra features, "future ke liye" scaffolding mat daalo (Ponytail discipline).
- **Server-side authorization.** Client-side check ko kabhi trust mat karo.
- **Errors chhupao mat** — stack trace/log rakho, user ko saaf message.
- **Timezones, encoding, concurrency** — teeno ko pehle din se sochо.
- **Dependencies:** har naye package se pehle poochho "kya native API kaafi hai?" (Lodash sirf `sortBy` ke liye = 181KB waste).

### 2.1 Launch se pehle 5 commands (AI code ke liye mandatory)

| # | Command | Kya pakadta hai |
|---|---|---|
| 1 | `npx knip` | Unused files + unused packages (AI purana code delete nahi karta) |
| 2 | `npx jscpd src` | Copy-paste duplicate code |
| 3 | `npx madge --circular src` | Circular imports (ajeeb bugs ki jarh) |
| 4 | `npx vite-bundle-visualizer` | Kaunsa package bundle kha raha hai |
| 5 | `npx react-scan init` | Bina wajah re-render hone wale components |

---

## 3. SECURITY — 20 pen-test level hacks (kya hota hai, kaise bacho)

| Hack | Kaise hota hai | Bachao |
|---|---|---|
| HTTP/2 Rapid Reset (CVE-2023-44487) | connection flood | server/proxy patched rakho |
| 52-char username (Okta) | long input se bypass | input length limits |
| SAML bypass (GitLab CVE-2024-45409) | forged SAML login | library update + signature verify |
| nOAuth email spoof | email claim spoof | verified email claim only |
| GraphQL aliases | brute force in one request | query depth/complexity limits |
| 2FA code replay | same code dobara | one-time use + short expiry |
| ReDoS regex | catastrophic regex | safe regex, timeouts |
| JWT alg confusion (RS256→HS256) | public key se sign | algorithm whitelist |
| Request smuggling (CL.TE) | proxy confuse | consistent header parsing |
| Cache poisoning | cache key manipulate | normalize + validate |
| Spoofed IP header (`trust proxy`) | rate limit skip | trusted proxy config |
| Views bypass RLS (Supabase) | view se RLS bypass | security_invoker views |
| `Math.random()` tokens | predictable | `crypto.randomUUID()` |
| Timing attack | response time se guess | constant-time compare |
| Padding oracle | cookie decrypt | AEAD ciphers |
| Prototype pollution | `__proto__` inject | object freeze/schema validate |
| SSTI | template mein code | sandboxed templates |
| XXE | XML external entity | disable DTD/entities |
| CSWSH (WebSocket hijack) | cross-origin WS | origin check |
| Unicode spoof | milta-julta username | normalize + confusables check |

### 3.1 20 login mistakes — "auth khud mat banao"

OTP bina rate limit · OTP API response mein · OTP kabhi expire na ho · "Email not found" se user reveal ·
no lockout · login check sirf frontend · JWT secret = "secret" · JWT decode but verify nahi ·
token localStorage mein · refresh token rotate na ho · logout session kill na kare · `isAdmin` frontend se ·
reset link do dafa chale · guessable reset token · email change bina password · purane sessions zinda ·
OAuth state unchecked · admin page sirf UI mein chhupi · default admin/admin123 · admin pe 2FA nahi.

**Fix:** established auth library (Better Auth / Clerk / Supabase Auth / Auth.js). Apna mat likho.

### 3.2 Security rules (project ke shuru mein likho)

- Input: Name letters only · Email real · Message plain text · SQL injection reject.
- Secrets vault mein: `STRIPE_KEY = vault("stripe")` — code mein kabhi nahi.
- 5 galat passwords ke baad lock · har page HTTPS · security updates monthly.
- Roles matrix: Owner all/all/yes · Staff assigned/–/– · Clients own/own/–.
- 30 min inactivity → sign out.

---

## 4. LEGAL — "the word is PER" (per visitor, per email, per child)

| Galti | Law | Cost |
|---|---|---|
| Signup pe age gate nahi | COPPA 16 CFR 312 | $53,000 **per child** |
| Google Fonts external load | GDPR Art. 82 (LG München I 3 O 1745/20) | €100 **per visitor** |
| Session replay default on | CIPA § 631 (California) | $5,000 **per session** |
| Email bina unsubscribe + address | CAN-SPAM 15 U.S.C. § 7704 | $53,000 **per email** |
| Renewal terms button ke paas nahi | CA B&P § 17603 | refund per renewal |
| DMCA agent register nahi ($6) | DMCA | $150,000 **per image** |

**Zero sales → $100,000.** Isliye launch se pehle: age gate, self-hosted fonts, replay off,
unsubscribe + postal address, renewal terms, DMCA agent.

**Data rules:** name/email yes · tax docs encrypted · SSN last 4 only · card **never stored** ·
upload→encrypt→store→30 days→delete · US CCPA, EU GDPR, UK GDPR, Canada PIPEDA.

**Licensing:** GPL/AGPL terms parho · Remotion company licence · yt-dlp sirf apni videos · font licenses check.

---

## 5. ARCHITECTURE — 102 + 97 item checklists ka nichod

**Core (102):** load balancing · rate limiting · env vars · secrets · authN/authZ · input validation ·
HTTP status · error handling · testing · DB indexing · migrations · backups · caching · CDN · logging ·
monitoring · timeouts · backoff · circuit breakers · reverse proxy · API gateway · Docker · queues · HTTPS ·
sessions · 2FA · SQLi/XSS/CSRF · dependency vulns · least privilege · pooling · normalization · soft deletes ·
file upload security · webhooks · background/cron jobs · cache invalidation · read replicas · scaling ·
stateless · health checks · graceful shutdown · alerting · tracing · structured logs · error tracking ·
uptime · feature flags · staging · IaC · code review · branching · semver · API docs · test pyramid ·
load testing · profiling · timezones · encoding · concurrency · async/await · memory leaks · cost monitoring ·
disaster recovery · GDPR · accessibility · responsiveness · performance budgets · tech debt · CSP · security headers ·
clickjacking · SSRF · open redirects · path traversal · command injection · mass assignment · IDOR · brute force ·
lockout · password reset · magic links · passkeys · SSO · RBAC · RLS · API keys · token refresh · cookie flags ·
secret rotation · audit logs · encryption at rest/in transit · hashing vs encryption · salting · pen testing · CI/CD.

**Distributed (97) — jab scale ho:** idempotency · saga · dead letter queue · pub/sub · event-driven ·
sharding · replication · leader election · CAP · eventual consistency · optimistic/pessimistic locking ·
distributed locks · deadlocks · autoscaling · load shedding · backpressure · blue-green · canary · rolling ·
probes · SLOs · error budgets · P99/tail latency · clock skew · chaos engineering · postmortems.

> Rule: solo project mein sab nahi chahiye — **pehle 20** (auth, validation, secrets, backups, logging,
> HTTPS, rate limit, error handling) kaafi hain. Baaki tab jab scale aaye.

---

## 6. VIDEO / AUDIO — pro pipeline

**Pipeline:** Record → Transcribe → Cut → Audio → Captions → Motion → Visual FX → Repurpose → Ship.

| Stage | Rule |
|---|---|
| Record | mic alag track · 3 takes per line · clap for sync · 1080x1920 canvas · raw read-only |
| Transcribe | Whisper/faster-whisper · word-level timestamps · **text se edit karo**, timeline se nahi |
| Cut | `-c copy` (no re-encode) · word se 0.1s pehle cut · J-cut (audio pehle) · jump cut 2–3s |
| Audio | voice/music alag (Demucs) · denoise pehle, level baad mein · **-14 LUFS** · -1 dB true peak · music 20 dB duck |
| Captions | 2–3 words per card · keyword colored · 90px margins · face na dhake · .srt + .ass |
| Motion | stills pehle render karo · cover frame 0s pe · spring easing · ek template per series |
| Ship | phone pe dekho · captions on · pehla frame = hook · 48h baad numbers log karo |

**FFmpeg one-liners:**
```bash
-ss 0:10 -to 0:40 -c copy      # cut without re-encode
loudnorm=I=-14                  # loudness standard
crop=ih*9/16:ih                 # 9:16 crop
subtitles=cap.srt               # burn captions
scale=1080:1920                 # vertical
-crf 18 -preset slow            # quality encode
```

**SFX rules (Claude ke sound ka fix):** SFX kabhi voice se upar nahi (voice -14, SFX -18…-20, music -22 LUFS) ·
1 transition = 1 SFX (sirf HIT pe) · logo sting exact frame pe · Openverse se liya to attribution likho.

**Video idea formula:** Hook (0–3s) → Pain (3–15s) → Math (15–18s) → Solution (18–28s) → Happy end (28–35s).

---

## 7. PLANNING DOCS — code se pehle

### 7.1 Chhota project — 6 documents (`/docs` folder)

`PRD.md` (7 features max) · `TRD.md` (pinned versions: React 18.3.1 / Tailwind 3.4.1 / Supabase / Clerk / Vercel) ·
`APP_FLOW.md` (Mermaid user journeys) · `DESIGN_BRIEF.md` (exact hex, fonts, anti-slop rule) ·
`SCHEMA.md` (ERD + RLS policies) · `IMPLEMENTATION_PLAN.md` (10–15 atomic tasks: Goal/Files/Acceptance/Do NOT).
**7th:** `DECISIONS.md` (kyun ye library/pattern chuna).

### 7.2 Security-sensitive project — 5 documents

Security rules · Login rules · Data rules · Threat map · Launch checklist (sign-off ke saath).

### 7.3 Bada project — 15 files

`CONSTRAINTS.md` (blacklist) · `ARCHITECTURE.md` · `DECISIONS.md` · `FLOW.md` · `CLAUDE.md` ·
`HANDOVER.md` · `CHECKLIST.md` · `BUGS.md` · `ROADMAP.md` · `ROLLBACK.md` · `DEPENDENCIES.md` ·
`DIFFS.md` · `ENV.template.md` · `MODELS.md` (kaunsa model kis subsystem ka) · `MENTAL-MODEL.md`.

> **Rule:** ek prompt = ek feature. ROADMAP atomic tasks mein tootay, warna AI ek saath sab bana ke
> sab tod deta hai.

---

## 8. TOKEN-SAVING — jab limit qareeb ho

```
10% left. Talk less.
No intro. No summary. No "You're absolutely right!"
Don't explain the code. Just write it.
One file. Not five.
Don't re-read the whole codebase. You read it an hour ago.
No apologies. No bold. No bullet points. Just words.
If you hit the limit mid-sentence, pick up exactly there after reset.
```

---

## 9. CONTENT / MARKETING — viral + honest

- **Hook pehle 3 second:** "Stop doing X" / "I tested Y for 30 days" / "Nobody tells you Z".
  "Hey guys" = 0 score (instagram-agent-skill ka hookscore: LENGTH/SPECIFICITY/STAKES/FRONTLOAD/ADDRESS).
- **No AI tells:** "It's not X, it's Y" · "Unlock" · "Elevate" · "Delve" · "In today's fast-paced…" — banned.
- **Har post mein ek real number** (Stripe se aaya hua, guess nahi).
- **Apni voice:** pehle 3 best posts se `my-voice` skill banao (skill-creator), phir har caption us se.
- **Tommy ke 4 rules (micro-SaaS):** (1) original mat banao — jo pehle se paisa kama raha hai wahi karo ·
  (2) ek feature pehle (3 ghante mein v1) · (3) public launch + khud DM karo · (4) jo cash print na kare, kill karo.
- **Reality check:** passive income ke numbers top 1% ke hain; shuru mein $0–50/mo; pehle 30–60 din mehnat.
- **YouTube:** ek video se 10 shorts; title/hook/script/thumbnail brief/SEO ke alag prompts (§10.4).

---

## 10. SEO / CONTENT SYSTEM — `seo-tools.md` se

### 10.1 Buniyadi farq

**Skill** = AI ko sikhata hai *kaam kaise* karna hai. **MCP** = real data deta hai (search, keywords, analytics).

### 10.2 Free-first stack (pehle ye — sab installed ya 1 file door)

| Kaam | Tool (skill / CLI / MCP) | Note |
|---|---|---|
| Skills | 349 skills: `seo-*` (kostja94, 32) · `seo-pack-*` (claude-seo, 30) · `content-seo`, `metadata-check`, `readability-check`, `static-seo`, `astro-seo` (jdevalk) · `openseo-*` (13), `bisibility-*` (20), `getcito-*` (30), `seomachine-*` (16), `opengsc-*` (8), `canonry-*` (2), `seoskill-*`, `codoseo-audit`, `dispatchseo`, `openserp-search`, `elmo-aeo` (open-source SEO platforms) · `article-writing`, `content-production`, `content-engine`, `brand-voice`, `deep-research`, `aeo` · `ig-*` (14) · `remotion-*` (14) · `humanizer` | bootstrap khud fetch karta hai (`scripts/install-skills`) |
| Search / research | Brave Search MCP + Playwright + Chrome DevTools + Context7 | **already connected** |
| Google data | GA4 official MCP (`analytics-mcp`), GSC (`uvx mcp-gsc`) | free; credentials file rakho → on ho jata hai (`MCP-MISSING.md`) |
| Crawl | Scrapling skill · `lychee` · `siteone-crawler` · `linkinator` · claude-seo crawlers | sab free, koi key nahi |
| Audit / CI | `lighthouse` · `unlighthouse` · `psi` · `pa11y` · `html-validate` · `sdtt` (structured-data-testing-tool) | npm globals, bootstrap mein |
| Style / quality lint | `vale` (Google + Microsoft + write-good styles; config `~/.config/vale/.vale.ini`), `textstat`, `langdetect` (research python) | `vale draft.md` kisi bhi folder se chalta hai |
| Data libs | advertools · pytrends · google-api-python-client · google-analytics-data · waybackpy | research python venv mein |
| SERP data (self-hosted) | `openserp` daemon `127.0.0.1:7000` + `openserp` MCP (`fast_search`) | Google/Bing/Yandex/Baidu/DuckDuckGo/Ecosia, koi key nahi, local scrape |
| AI visibility (AEO/GEO) | `limelit` (1515) + `canonry` (4100) daemons aur unke MCP servers; skills `elmo-aeo`, `canonry-*`, `getcito-*` | local SQLite store; paid API keys optional |
| Site audit CLI + MCP | `codoseo mcp` (115 SEO checks + 9 AI/GEO), `seo mcp serve` (GSC/GA4/Bing), skills `codoseo-audit`, `seoskill-seo` | stdio, on-demand |
| Self-hosted platforms (Docker) | OpenSEO (3001), CrawlSEO (3000) auto; RankMeFast, Bisibility, All-In-One, SerpBear, OpenGSC, SEOnaut, DispatchSEO, GetCito, KeywordPro, Elmo on demand (`scripts/install-seo-stack --up NAME`) | `~/.local/share/hdf/seo-stack/`, `.env` local; details `docs/open-source-seo-stack.md` |

**Free-first rule:** Ahrefs/Semrush jaisa **bada backlink index** aur **saalon ki rank history** free tools mein nahi
milta — wahan GSC + Common Crawl + Wayback + advertools/bing webmaster se kaam chalao. Jo cheez public data + crawl
se nikal aati hai (on-page audit, schema, CWV, keywords via gtrends, internal links, AI/GEO checks) uske liye
paid tool zaroori nahi. Firecrawl aur Perplexity jaan boojh ke nahi (key-paid, kaam free stack se hota hai).

### 10.3 Professional stack (sirf tab jab subscription ho)

DataForSEO (usage-based, best value) · Ahrefs/Semrush (agar subscription ho) · Frase ya Surfer (content optimization) ·
Copyleaks/GPTZero/Originality.ai (plagiarism + AI detection — **scores proof nahi, review karo**; free alternative:
`aegis-integrity` + `content-integrity` MCP (AI-text judgement 100MilionSeek API se; local model nahi) — `docs/content-integrity.md`).

### 10.4 Article ka 9-step flow (har step ek skill/MCP)

```
Topic → Keywords → Competitor/evidence → Brief → Writing → Edit → Fact-check → SEO audit → Human approve
```

YouTube ke liye 10 prompts ka order: Niche Score → Channel Identity → Competitor DNA → SEO Keyword Miner →
30-Day Planner → Title Generator → Hook Builder → Script Ghostwriter → Thumbnail Brief → Partner Map.

### 10.5 Quality gate (16 checks — bina inke "final" nahi)

Keywords researched · SERP intent verified · competitor gaps · original info/analysis · primary sources ·
har claim verified · koi fake stat/quote nahi · koi invented experience nahi · koi copied passage nahi ·
no keyword stuffing · natural voice · grammar/readability · metadata + internal links · plagiarism scan ·
AI detection reviewed · **human approval**.

> Google ki guidance: original research + helpful + reliable + added value. AI use karna violation nahi;
> mass-produced low-value content spam hai. Isliye human edit lazmi.

### 10.6 Keyword ka dhang (`keywords.md` se)

Long-tail + intent wale keywords: "free ai note takers", "best free ai note takers", "free ai note takers for zoom",
"is summary ai note taker free" — generic "AI" ya "notes" nahi. Har article ek intent, ek cluster.

---

## 11. KYA INSTALL HAI / KYA NAHI — ek nazar

**Installed (verified 20 Dec 2026):** 349 fetched skills + 6 local = **355** in `~/.claude/skills` and `~/.agents/skills`
(37 upstream repos, `manifest/skills.tsv`) · 14 always-on MCPs (brave-search, playwright, context7, chrome-devtools,
serena, github, cloudflare, **canonry, codoseo, openserp, limelit, seoskill, aegis-integrity, content-integrity**) + key-gated rows jo credentials
file par khud on hote hain (`manifest/mcp-optional.tsv`: GA4, GSC, exa, tavily, paper-search, figma, notion, crawlseo) ·
content integrity: AEGIS 3.7.2 (pipx, AGPL-3.0) + 4 cloned apps; AI-text judgement 100MilionSeek API se (`docs/content-integrity.md`) ·
CLIs (bootstrap, koi sudo nahi): ffmpeg, yt-dlp, node 24, python 3.14, gh, vercel, wrangler, uv, pipx, whisper,
vale 3.32.0, lychee 0.24.2, siteone-crawler 2.5.1, lighthouse, unlighthouse, psi, linkinator, sdtt, pa11y, html-validate, analytics-mcp ·
**SEO stack:** `openserp`, `limelit`, `codoseo` (`~/.local/bin`), `seo` + `cnry`/`canonry-mcp` (npm global) ·
systemd user daemons `canonry-serve` (4100), `limelit-llm-proxy` (8899), `limelit-serve` (1515), `openserp-serve` (7000), loopback only ·
Docker platforms `manifest/seo-stack.tsv` → `~/.local/share/hdf/seo-stack/` ·
claude-seo Python runtime `~/.local/share/claude-seo/.venv` (bootstrap khud banata hai) · agents: claude, codex, gemini, opencode.
· Claude plugin: superpowers (`manifest/claude-plugins.tsv`).

**Missing / abhi nahi:** keys nahi hain (figma, notion, GA4 creds, GSC client secrets, exa, tavily, crawlseo) — file rakhte hi on ·
`imagemagick`, `docker` (apt + tumhara sudo password) — Docker ke baghair SEO stack sirf clone karta hai, daemons phir bhi chalte hain ·
`ollama` (local runtime, manual) · paid: DataForSEO, Ahrefs, Semrush, Frase, Surfer, Copyleaks, GPTZero, Originality.ai ·
manim/librosa/demucs/moviepy/rembg (research-libs mein nahi; chahiye to add karo) · Blender MCP ·
firecrawl/perplexity MCP jaan boojh ke nahi.

**Exact commands:** `bootstrap.sh` (menu) hi sab kuch karta hai — packages config `manifest/packages.tsv`, skills `manifest/skills.tsv`,
MCP `manifest/claude-mcp.tsv` + `manifest/mcp-optional.tsv`, SEO stack `manifest/seo-stack.tsv` + `configs/seo/`,
key-gated setup `configs/knowledge/MCP-MISSING.md`, poori tafseel `docs/open-source-seo-stack.md`.

---

## 12. Ye file kaise badalti hai

- Naya rule mile → yahan add karo (ek line, actionable).
- Rule badle → purana hatao, naya likho; commit message mein "kaun sa rule, kya badla, kyun".
- Ye file **source of truth** hai; `~/.config/hdf/knowledge/decisions.md` iska chhota operational version hai.
- Global rules mein add karne ka tareeqa: §12 (upar).

_Source: private research archive (saari files) · Compiled: 2026-12-19_
