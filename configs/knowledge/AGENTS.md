# Agent Pack — Knowledge Entry

> Ye file **har agent session mein parhne wali** cheez hai. Isay sab agents parhte hain
> (Claude Code, Codex, OpenCode, Gemini, Qwen — sab) kyunki ye `~/.claude/CLAUDE.md` aur
> `~/.codex/AGENTS.md` ke `@` include / pointer se judti hai.
> Ye rules ek private research archive se nikale gaye hain (design, code, security, video, SEO notes).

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
| `~/.agents/skills/` | Installed skills (~349 fetched + 6 local) — `SKILL.md` files | Jab task kisi skill ka ho |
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
Skill files repo mein commit nahi hoti — `bootstrap.sh` unhe `manifest/skills.tsv` ke upstream repos se fetch karke `configs/agents/skills/` mein rakhta hai aur link karta hai. Refresh: `bash bootstrap.sh` (choice 4, skills).
List: `ls ~/.agents/skills/`.
MCP health: `claude mcp list`.

### 0.3 Media aur research tools

`bash bootstrap.sh` → choice 3 (packages) in sab ko laata hai:

| Tool | Kaam | Command |
|---|---|---|
| `ffmpeg` | video/audio cut, encode, frames nikalna | `ffmpeg -i in.mp4 ...` |
| `yt-dlp` | video/audio download (editing ya transcription ke liye) | `yt-dlp URL` |
| `imagemagick` | image resize/crop/convert/thumbnail | `magick input.png -resize 1200x ...` |
| `whisper` | speech-to-text (`whisper-ctranslate2`) | `whisper-ctranslate2 audio.mp3 --model small` |
| `research-python` | research venv, libs `manifest/research-libs.txt` mein | `~/.local/share/hdf/research-venv/bin/python` |

Research venv alag hai kyunki usme third-party wheels hain, config nahi. Check: `bash scripts/install-research-libs --check`.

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
- Library/API ka faisla: pehle Context7 MCP se docs dekho (mojood hai). Web search = brave-search MCP (+ Exa jab key ho).
- Web page padhna ho: `scrapling` skill + Playwright (free, har machine par); `siteone-crawler` / `lychee` crawl aur link check ke liye.
- SEO/content ka kaam: `seo-*` (kostja94: keyword research, cluster, mapping, content-optimization, eeat-signals, backlink-analysis, serp-features, internal-links, core-web-vitals, ai-traffic...) aur `seo-pack-*` (claude-seo: 30 skills + Python runtime `~/.local/share/claude-seo/.venv`), `content-seo`/`metadata-check`/`readability-check` (jdevalk), `article-writing`, `content-production`, `content-engine`, `aeo`, `humanizer`.
- Open-source SEO stack: self-hosted SERP data `openserp` (daemon 127.0.0.1:7000 + MCP `openserp`), AI visibility `limelit` (1515) + `canonry` (4100) MCP, audits `codoseo` MCP + `seoskill` MCP; skills `openseo-*`, `bisibility-*`, `getcito-*`, `seomachine-*`, `opengsc-*`, `canonry-*`, `codoseo-audit`, `dispatchseo`, `openserp-search`, `elmo-aeo`. Docker platforms (OpenSEO, CrawlSEO, ...) `~/.local/share/hdf/seo-stack/` mein — tafseel `docs/open-source-seo-stack.md`.
- Google data: GA4 official MCP (`analytics-mcp`) + GSC (`uvx mcp-gsc`) — credentials file `~/.config/secrets/` mein rakho, row khud on ho jayegi (`MCP-MISSING.md`). Free alternatives jab creds na hon: Common Crawl + Wayback (`waybackpy`), `advertools`, `pytrends`.
- Codebase samajhna ho: graphify / Serena MCP.

**Kaam ke aakhir mein:**
- Kaam khatam hone se pehle verify karo; chupke se "done" mat kaho.

---

## 2. MCPs — kya mojood hai, kya nahi

**Mojood (verified 21 Dec 2026, `claude mcp list` — sab connected):**
`brave-search` · `playwright` · `apex-context7` · `apex-chrome-devtools` · `apex-serena` · `apex-github` · `cloudflare` ·
`canonry` · `codoseo` · `openserp` · `limelit` · `seoskill` (local SEO servers) ·
`aegis-integrity` + `content-integrity` (local plagiarism / AI-text / citation gate — koi key nahi; `manifest/claude-mcp.tsv`, details `docs/content-integrity.md`) —
sab `manifest/claude-mcp.tsv` se; OpenCode aur Claude Desktop (`scripts/install-desktop-mcp`) mein bhi mirror hote hain.

**Mojood hain magar credentials nahi (file rakhte hi on ho jate hain):**
`google-analytics` (official `analytics-mcp`) · `google-search-console` (`uvx mcp-gsc`) · `exa` · `tavily` · `paper-search` (key nahi, marker file) · `figma` · `notion` · `crawlseo` (local CrawlSEO instance ka access key)

**Jaan boojh ke nahi:** `firecrawl` · `perplexity` (paid keys; kaam Scrapling + Playwright + `lychee`/`siteone-crawler` + Brave Search se hota hai) · `github` official MCP (duplicate) · `fal.ai` · 21st.dev (paid/key) · Blender (local addon).

Details: `MCP-MISSING.md`. Key file rakho aur `bash bootstrap.sh` (choice 5, MCP registrations) chalao — `scripts/install-mcp-optional` (`manifest/mcp-optional.tsv`) unhe khud register karta hai. Key value na `~/.claude.json` mein jaati hai na OpenCode config mein; command use run time pe key file se padhta hai.

**Dono agents:** har MCP (always-on aur key-gated) Claude Code (`~/.claude.json`) aur OpenCode (`~/.config/opencode/opencode.json` → `mcp.servers`) dono mein register hota hai — ek hi manifest (`manifest/claude-mcp.tsv` + `manifest/mcp-optional.tsv`), conversion `scripts/opencode-mcp` karta hai. OpenCode plugin list `manifest/opencode-plugins.txt` se aati hai (`scripts/install-opencode-plugins`). Slash commands `configs/agents/commands/*.md` mein ek dafa likhi hui hain aur `~/.claude/commands/` + `~/.config/opencode/commands/` dono mein link hoti hain.

**Jo MCPs nahi hain magar CLI/extension hain:**
`ffmpeg` · `yt-dlp` · `vercel` · `gh` · `apify` · Ollama · Claude in Chrome (extension) · Figma/Notion/etc. ke liye CLI nahi, sirf MCP.

---

## 3. Skills — 349 fetched + 6 local (fetched from upstream)

`ls ~/.agents/skills/` se dekho. Groups:
- **Design:** ui-ux-pro-max, design, design-system, awesome-design-md, brand, banner-design, slides, openui, ui-styling, web-perf
- **Cloudflare:** cloudflare, cf-cli, wrangler, workers-*, durable-objects, sandbox-*, nextjs-on-cloudflare, frameworks-on-cloudflare, turnstile-spin, gateway-workers, cloudflare-one*
- **Engineering:** superpowers (plugin), reverse-engineer-anything, agents-sdk
- **Upstream se fetch hone wale:** taste-skill, apple-design, emil-design-eng, humanizer, last30days, diagram-design, hallmark, marketingskills (53), ponytail (7), seed-skill (11), scrapling, impeccable, graphify, cloudflare (25), design set (8), openui, reverse-engineer-anything
- **SEO / content (naya):** `seo-*` (kostja94, 32: keyword-research, keyword-clustering, keyword-mapping, keyword-opportunity, competitor-research, content-optimization, eeat-signals, entity-seo, backlink-analysis, parasite-seo, serp-features, featured-snippet, internal-links, core-web-vitals, crawlability, indexing, indexnow, rendering, robots, sitemap, gsc, monitoring, ai-traffic, traffic, geo, titles, descriptions, headings, metadata, url-structure, image, video) · `seo-pack-*` (claude-seo, 30: seo, seo-audit, seo-technical, seo-content, seo-schema, seo-sitemap, seo-local, seo-maps, seo-backlinks, seo-google, seo-geo, seo-sxo, seo-cluster, seo-ecommerce, seo-hreflang, seo-images, seo-programmatic, seo-page, seo-plan, seo-flow, seo-drift, seo-publish, seo-competitor-pages, seo-content-brief, seo-agentic, seo-bing, seo-dataforseo, seo-posthog, seo-shopify, seo-image-gen) · `content-seo`, `metadata-check`, `readability-check`, `static-seo`, `astro-seo` (jdevalk) · `article-writing`, `content-production`, `content-creator`, `content-engine`, `brand-voice`, `deep-research`, `crosspost`, `market-research`, `aeo`, `content-humanizer`, `campaign-analytics`, `competitor-alternatives`, `launch-strategy`, `email-sequence`, `local-seo-manager`, `social-media-analyzer`, `youtube-full`, `x-twitter-growth`, `x-api`
- **Open-source SEO platforms:** `openseo-*` (every-app/open-seo, 13) · `bisibility-*` (20) · `getcito-*` (30) · `seomachine-*` (16) · `opengsc-*` (8) · `canonry-*` (2) · `seoskill-*`, `codoseo-audit`, `dispatchseo`, `openserp-search`, `elmo-aeo` — self-hosted tools ke saath aate hain, daemons/MCP `docs/open-source-seo-stack.md`
- **Instagram / video:** `ig-*` (14: audit, caption, carousel, comment, dm, plan, profile, reel, reply, repurpose, story, viral) · `remotion-*` (14) · `remocn` · `skill-creator`

**Kab use karo:**
- UI/UX ka kaam → `ui-ux-pro-max` + `design` (+ taste-skill jab business/visitor design ho)
- Animation/motion → `emil-design-eng` (+ apple-design principles)
- Frontend views → `openui`, `ui-styling`, `banner-design`
- Copy likhna → `humanizer` (AI smell hatao)
- Marketing/SEO/CRO → `marketing-skills` (cro, seo-audit, copywriting, pricing…)
- SEO audit / technical / keywords → `seo-pack-seo-audit` (poore 30-skill pack ka entry) + `seo-keyword-research` + `seo-keyword-clustering`; publish se pehle `content-seo` + `readability-check` + `metadata-check`
- Article likhna (research se publish tak) → `article-writing` / `content-production` + `deep-research`; AEO/GEO ke liye `aeo` + `seo-geo-strategy`
- Fundraising/startup → `seed-skill`
- Codebase map → `graphify`; Code kam → `ponytail` (kam code likhne ka discipline)
- Planning → `superpowers` plugin (Brainstorm→Plan→Execute)

> **Note:** `impeccable`, `graphify` installation men install hain; skills list mein `ls` se confirm karo.
> Skills ka detail har skill ke `SKILL.md` mein hai — wahi authoritative hai.

---

## 4. Prompts — file kahan hai

`~/.config/hdf/knowledge/prompts.md` mein copy-paste ready prompts hain (jahan prompt lamba hai wahan core version; poora
verbatim private archive mein hai).

---

## 5. Ye file khud kaise update hoti hai

- Manual: edit karo (ye repo/backup mein hai).
- Naya skill: `manifest/skills.tsv` mein upstream add karo → `bash bootstrap.sh` (choice 4, skills) (fetch + link dono).
- Naya MCP: `manifest/secrets.tsv` mein key path daalo, key file rakho → `bash bootstrap.sh` (choice 5, MCP registrations) — Claude aur OpenCode dono mein register ho jayega.
- Naya plugin: `manifest/claude-plugins.tsv` (Claude) aur `manifest/opencode-plugins.txt` (OpenCode) dono mein add karo → `bash bootstrap.sh` (choice 5).
- Naya slash command: `configs/agents/commands/<name>.md` banao → `bash bootstrap.sh` (choice 2, links). `scripts/install-agent-commands` dono agents ke link rows khud add karta hai.
- Naya rule: `decisions.md` mein likho, yahan ek line ka pointer do.

_Source: private research archive · Verified: 18 Dec 2026_
