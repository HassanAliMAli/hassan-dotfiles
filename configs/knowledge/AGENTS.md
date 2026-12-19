# Agent Pack — Knowledge Entry

> Ye file **har agent session mein parhne wali** cheez hai. Isay sab agents parhte hain
> (Claude Code, Codex, OpenCode, Gemini, Qwen — sab) kyunki ye `~/.claude/CLAUDE.md` aur
> `~/.codex/AGENTS.md` ke `@` include / pointer se judti hai.
> Source: `~/Desktop/Content/important_organized.md` (Meta AI chat, 44 reels). Turn tags `[Txx]` = wahan se.

---

## 0. Is pack mein kya hai aur kaise use karna hai

| File | Kya | Kab parho |
|---|---|---|
| `AGENTS.md` | Yehi — entry point | Har session ke shuru mein |
| `decisions.md` | Design + engineering + security ke **faisle** — jab choice ho | Jab kuch banane/badalne lage ho |
| `playbook.md` | Checklists: launch se pehle, login security, design polish | Kaam ship karne se pehle |
| `prompts.md` | Copy-paste prompts (dashboard, video, docs) | Jab user aisa maange |
| `rules.md` | **Best practices master** — design, code, security, legal, architecture, video, docs, content, SEO (12 sections) | Har kaam shuru karne se pehle |
| `prompts-pack.md` | 76 ready master prompts (dashboard, motion, video, design, docs, business, research, YouTube, sound, SEO) — `prompts.md` ka superset | Jab user aisa kaam maange; "prompts-pack §X use karo" |
| `global-rules.md` | **Universal one-liners** — har project type (Android/Windows/Linux/web/backend/CLI/data-trading) ke liye, P0–P3 priority order. Project ka AGENTS.md is se upar. | Har naye project mein; project-specific file na ho to yehi baseline |
| `~/.agents/skills/` | Installed skills (~137) — `SKILL.md` files | Jab task kisi skill ka ho |
| `MCP-MISSING.md` | Jo MCPs install nahi ho sakte (key nahi hai) | Jab user uska zikr kare |

### 0.1 Authority (kis se kis ne tarjeeh deni hai)

1. User ki baat (is session mein) — sab se ooncha.
2. Project ka `CLAUDE.md` / `AGENTS.md` + global rules.
3. Ye knowledge pack (`decisions.md`, `playbook.md`).
4. Skills ke `SKILL.md` — jab matching task ho, unka workflow follow karo.
5. General best practice / memory — sirf jab upar kuch na bole.

**Rule:** Ye pack **us waqt** use karo jab user na bole bhi — "khud best decision do" ka matlab yahi hai.
Lekin jahan user ka faisla ho (product decision, paisa, deploy), wahan poochho — pack sirf technical/quality ke
default deta hai.

### 0.2 Kaise pata karein ke skill mojood hai

Skills `~/.agents/skills/` mein symlink hain (sab agents ke liye), aur `~/.claude/skills/` mein bhi.
Skill files repo mein commit nahi hoti — `bootstrap.sh` unhe `manifest/skills.tsv` ke upstream repos se fetch karke `configs/agents/skills/` mein rakhta hai aur link karta hai. Refresh: `bash bootstrap.sh --skills`.
List: `ls ~/.agents/skills/`.
MCP health: `claude mcp list`.

---

## 1. Global default (agar user kuch na bole)

Ye "bina bole best decision" ke rules hain — `decisions.md` se nichod:

**Design (UI banate waqt):**
- Ek primary action per screen. Spacing 8px grid. Radius consistent (ek system).
- Colors: black/white/gray + **ek** accent. Purple gradient + glow + 3 stripe cards = AI slop — mat karo.
- Typography: SF Pro / Inter style. Italic serif headline + cream background = "new slop" — mat karo.
- Motion purposeful ho (0.3s spring); har cheez animate mat karo. `prefers-reduced-motion` respect karo.
- Mobile-first; `svh` use karo (mobile bar se bachne ke liye); layout horizontal scroll na kare.
- Text 12px se kam nahi; focus ring kabhi hide na karo.

**Code (likhe waqt):**
- Pehle plan (Superpowers jaisa): non-trivial kaam = likhne se pehle chhota plan.
- Sirf zaroori code — faltu abstraction/feature mat daalo (AI bloat se bachao).
- Auth khud mat likho — library use karo. Secrets vault mein (`~/.config/secrets/*.key`), code mein kabhi nahi.
- Server-side authorization; client-side check ko trust mat karo.
- Launch se pehle: `npx knip`, `npx jscpd src`, `npx madge --circular src`, `npx vite-bundle-visualizer`, `npx react-scan init`.
- Error ko chhupao mat; jhooti kamyabi ka dawa mat karo. Jo verify nahi hua, likho "verify nahi hua".

**Research (jab maloom na ho):**
- Library/API ka faisla: pehle Context7 MCP se docs dekho (mojood hai). Web search = brave-search MCP.
- Web page padhna ho: Firecrawl MCP (agar key ho), warna playwright/browser.
- Codebase samajhna ho: graphify / Serena MCP.

**Kaam ke aakhir mein:**
- `brain_session_log` se digest likho (Second Brain) — ye global rule hai (`~/.claude/CLAUDE.md`).
- Kaam khatam hone se pehle verify karo; chupke se "done" mat kaho.

---

## 2. MCPs — kya mojood hai, kya nahi

**Mojood (verified 18 Dec 2026, `claude mcp list` — sab connected):**
`apex-brain` · `brave-search` · `playwright` · `apex-context7` · `apex-chrome-devtools` · `apex-serena` · `apex-github` · `cloudflare`

**Mojood hain magar key nahi (install ho sakte hain jab key aaye):**
`figma` · `firecrawl` · `notion` · `perplexity` · `github` (@modelcontextprotocol/server-github) · `blender` · `fal.ai`

Details: `MCP-MISSING.md`. Key file rakho aur `bash bootstrap.sh --mcp` chalao — `scripts/install-mcp-optional` (`manifest/mcp-optional.tsv`) unhe khud register karta hai. Key value `~/.claude.json` mein nahi jaati; command use run time pe key file se padhta hai.

**Jo MCPs nahi hain magar CLI/extension hain:**
`ffmpeg` · `yt-dlp` · `vercel` · `gh` · `apify` · Ollama · Claude in Chrome (extension) · Figma/Notion/etc. ke liye CLI nahi, sirf MCP.

---

## 3. Skills — ~137 installed (fetched from upstream)

`ls ~/.agents/skills/` se dekho. Groups:
- **Design:** ui-ux-pro-max, design, design-system, awesome-design-md, brand, banner-design, slides, openui, ui-styling, web-perf
- **Cloudflare:** cloudflare, cf-cli, wrangler, workers-*, durable-objects, sandbox-*, nextjs-on-cloudflare, frameworks-on-cloudflare, turnstile-spin, gateway-workers, cloudflare-one*
- **Engineering:** superpowers (plugin), reverse-engineer-anything, agents-sdk
- **Upstream se fetch hone wale:** taste-skill, apple-design, emil-design-eng, humanizer, last30days, diagram-design, hallmark, marketingskills (53), ponytail (7), seed-skill (11), scrapling, impeccable, graphify, cloudflare (25), design set (8), openui, reverse-engineer-anything

**Kab use karo:**
- UI/UX ka kaam → `ui-ux-pro-max` + `design` (+ taste-skill jab business/visitor design ho)
- Animation/motion → `emil-design-eng` (+ apple-design principles)
- Frontend views → `openui`, `ui-styling`, `banner-design`
- Copy likhna → `humanizer` (AI smell hatao)
- Marketing/SEO/CRO → `marketing-skills` (cro, seo-audit, copywriting, pricing…)
- Fundraising/startup → `seed-skill`
- Codebase map → `graphify`; Code kam → `ponytail` (kam code likhne ka discipline)
- Planning → `superpowers` plugin (Brainstorm→Plan→Execute)

> **Note:** `impeccable`, `graphify` installation men install hain; skills list mein `ls` se confirm karo.
> Skills ka detail har skill ke `SKILL.md` mein hai — wahi authoritative hai.

---

## 4. Prompts — file kahan hai

`~/.config/hdf/knowledge/prompts.md` mein copy-paste ready prompts (poore verbatim) hain. Poora raw chat:
`~/Desktop/Content/important_breakdown.md`.

---

## 5. Ye file khud kaise update hoti hai

- Manual: edit karo (ye repo/backup mein hai).
- Naya skill: `manifest/skills.tsv` mein upstream add karo → `bash bootstrap.sh --skills` (fetch + link dono).
- Naya MCP: `manifest/secrets.tsv` mein key path daalo, key file rakho → `bash bootstrap.sh --mcp`.
- Naya rule: `decisions.md` mein likho, yahan ek line ka pointer do.

_Source: `~/Desktop/Content/important_organized.md` · Verified: 18 Dec 2026_
