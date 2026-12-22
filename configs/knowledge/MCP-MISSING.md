# MCP-MISSING.md — Jo MCPs abhi install nahi ho sakte

> `bootstrap.sh` (choice 5) do qism ke MCP add karta hai:
> 1. **Always-on** (`manifest/claude-mcp.tsv`) — key nahi chahiye, har machine par lagte hain.
> 2. **Key-gated** (`manifest/mcp-optional.tsv`) — sirf tab lagta hai jab uska file `~/.config/secrets/` mein mojood **aur khali na** ho.
>
> Jab credentials aa jayein: file rakh do aur `bash bootstrap.sh` (choice 5, MCP registrations) chalao — row khud on ho jayegi. Key value `~/.claude.json` mein nahi likhi jati; command run time par file se padhta hai.

## Local SEO MCPs (installed, key nahi chahiye, already connected)

`manifest/claude-mcp.tsv` — dono agents mein register, 20 Dec 2026 ko `claude mcp list` par connected.

| MCP | Command | Kya karta hai | Daemon |
|---|---|---|---|
| **openserp** | `openserp-mcp --stdio` (`OPENSERP_BASE_URL=http://127.0.0.1:7000`) | self-hosted SERP search (Google, Bing, Yandex, Baidu, DuckDuckGo, Ecosia), `fast_search` | `openserp-serve` unit, port 7000 |
| **limelit** | `limelit-run mcp -config ~/.local/share/hdf/seo-stack/limelit/limelit.yaml` | AI-search visibility (AEO/GEO) tracking, local SQLite | `limelit-serve` unit (port 1515), `limelit-llm-proxy` unit (port 8899) and `litellm-proxy` unit (port 8787) |
| **canonry** | `canonry-mcp` | AEO/GEO tracking + local store (`~/.canonry/`) | `canonry-serve` unit, port 4100 |
| **codoseo** | `codoseo mcp` | 115 SEO checks + 9 AI/GEO checks, local crawler | koi nahi (stdio, on demand) |
| **seoskill** | `seo mcp serve` | GSC/GA4/Bing data ke upar Ian Nuttall ka SEO toolkit | koi nahi (stdio, on demand) |

Teen daemons `scripts/install-seo-services` se lagte hain (bootstrap ka `stack` step, menu choice `0`), loopback par.
Status: `scripts/install-seo-services --status` · logs: `journalctl --user -u canonry-serve -u limelit-serve -u openserp-serve -n 50`.

## Local content-integrity MCPs (installed, key nahi chahiye)

| MCP | Command | Kya karta hai | Kya chahiye |
|---|---|---|---|
| **aegis-integrity** | `aegis-mcp` (pipx `aegis-integrity` 3.7.2) | n-gram + semantic plagiarism, citations, stylometry, AI-text signals, self-plagiarism index | koi key nahi; offline. AGPL-3.0 |
| **content-integrity** | `content-integrity-mcp` (`configs/content-integrity/server.py`) | `integrity_status`, `integrity_report`, `check_ai_text`, `ask_100milionseek`, `check_citations`, `index_add`, `index_status` — AEGIS + self-hosted apps, aur AI-text judgement + explanation **100MilionSeek** se | venv `~/.local/share/hdf/content-integrity-venv` (`scripts/install-content-integrity-mcp`); LiteLLM proxy (:8787) on hona chahiye |

AI-text judgement, report explanation aur `ask_100milionseek` sab 100MilionSeek API calls hain — laptop par koi model nahi chalta.
Desklib/Vanguard CPU classifiers bilkul optional hain: `scripts/install-content-integrity-mcp --with-local-models` (~1.2 GB torch + ~1.6 GB weights har model), phir `CI_LOCAL_MODELS=1`.
Apps (clone ho chuke, Docker par on demand): Noplag :8100, Plagcheck :8000/:8501, Veritext :8300 (native), SearXNG :8180 —
`scripts/install-content-integrity --status|--up NAME`. Poori tafseel: `docs/content-integrity.md`.
TextReuse (R package), Binoculars, Fast-DetectGPT, Local AI Detector (browser extension) install nahi — wajah docs mein.

## Key-gated MCPs (installed, sirf credentials ka intezar)

| MCP | Package (verified) | Enabling file | Kya karta hai |
|---|---|---|---|
| **Google Analytics 4** (official) | `analytics-mcp` 1.1.1 — `googleanalytics/google-analytics-mcp` | `~/.config/secrets/google-credentials.json` | GA4 reports: traffic, landing pages, conversions. Google ka apna server |
| **Google Search Console** | `mcp-gsc` 0.1.0 — `AminForou/mcp-gsc` (official GSC MCP exist nahi karta) | `~/.config/secrets/gsc-client-secrets.json` | Queries, pages, impressions, CTR, position, sitemap status |
| **Exa** | `exa-mcp-server` 3.7.0 | `~/.config/secrets/exa.key` | Neural web search + page content (Brave ke saath breadth) |
| **Tavily** | `tavily-mcp` 0.2.22 | `~/.config/secrets/tavily.key` | Search + extract, free tier |
| **Paper Search** | `paper-search-mcp` 0.1.4 — `uvx --with 'mcp<2' paper-search-mcp` (mcp 2.x ne FastMCP rename kiya, isliye pin) | `~/.config/secrets/paper-search.enabled` | arXiv / PubMed / bioRxiv — fact-check ke liye scholarly sources (key nahi; marker file rakho) |
| **Figma** | `figma-developer-mcp` 0.13.3 | `~/.config/secrets/figma.key` | Figma files read/edit — design to code |
| **Notion** | `@notionhq/notion-mcp-server` 2.6.2 | `~/.config/secrets/notion.key` | Docs read/write/update |
| **CrawlSEO** | `@crawlseo/mcp` | `~/.config/secrets/crawlseo.key` | Self-hosted CrawlSEO instance ka MCP: audits, vitals, GSC/Bing data (key app ke Settings → MCP se milti hai) |

## Google credentials kaise banayein (dono free)

**GA4 (service account — simplest):**
1. Google Cloud Console → naya project → **Google Analytics Data API** enable karo.
2. IAM → Service Accounts → create → key (JSON) download karo.
3. GA4 Admin → Property Access Management → us service-account email ko **Viewer** do.
4. File ko `~/.config/secrets/google-credentials.json` par rakho (`chmod 600`).
5. `bash bootstrap.sh` → choice 5.

**Search Console (OAuth desktop app):**
1. Google Cloud Console → **Search Console API** enable karo → OAuth consent screen (External, test user = tum).
2. Credentials → OAuth client ID → **Desktop app** → JSON download karo.
3. File ko `~/.config/secrets/gsc-client-secrets.json` par rakho.
4. `uvx mcp-gsc` pehli dafa browser khol ke login maangega (tumhara GSC account).

## Jaan boojh ke install nahi kiye

| Cheez | Kyun nahi | Uski jagah kya |
|---|---|---|
| **Firecrawl** | Paid key; kaam free tools se ho jata hai | Scrapling skill + Playwright + `lychee` + `siteone-crawler` |
| **Perplexity** | Paid key; cited answers ka kaam already covered | Brave Search MCP + Exa (jab key ho) + `deep-research` skill |
| **DataForSEO / Ahrefs / Semrush MCP** | Paid subscription | `seo-pack-*` (30 skills) + Common Crawl + Wayback + GSC/GA4 data |
| **21st.dev Magic** | Key + UI components ke liye free alternatives mojood | `ui-ux-pro-max`, `hallmark`, `design-system` skills |
| **fal.ai** | Paid image/video generation | `image` skill + local tools |
| **GitHub (official MCP)** | Duplicate — `apex-github` already connected | `apex-github` |
| **Blender** | Local addon + Python server chahiye, npm package nahi | abhi nahi |

## Jo MCP hain hi nahi (sirf CLI / extension)

| Cheez | Kya hai | Install |
|---|---|---|
| ffmpeg / imagemagick | CLI | `bash bootstrap.sh` (packages) |
| yt-dlp / whisper | CLI | `bash bootstrap.sh` (packages) |
| vercel / gh | CLI | `bash bootstrap.sh` (packages) |
| Ollama | local runtime | `curl -fsSL https://ollama.com/install.sh \| sh` |
| Claude in Chrome | browser extension | Chrome Web Store |
| Gmail / Calendar / Drive / Slack / Zapier | integrations (MCP nahi) | alag connectors |
| openserp / limelit / codoseo / cnry / seo | CLI + MCP — MCP already connected hai | `bash bootstrap.sh` (packages) |

## Verify (kabhi bhi)

```bash
claude mcp list                                  # Claude Code: sab servers + health
python3 -c 'import json;print(sorted(json.load(open("'"$HOME"'/.config/opencode/opencode.json"))["mcp"]["servers"]))'  # OpenCode
ls ~/.config/secrets/                            # kaunsi file mojood hai (naam only)
scripts/install-mcp-optional --dry-run           # kaunsi row on/off hai
scripts/install-seo-services --status            # local SEO daemons (4100/8899/1515/7000)
scripts/install-seo-stack --status               # Docker SEO platforms
claude mcp get paper-search                      # scope: user (har project mein visible)
```

_Source: private research archive §01 · npm/PyPI + `claude mcp list` verified 20 Dec 2026._
