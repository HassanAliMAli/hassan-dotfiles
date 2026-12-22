# What is included

> Moved from the README. The short version is in the
> [README](../../README.md#what-you-get); this page is the full reference.
> The full inventory: every tool, skill pack and service this repo installs.

| Area | Configuration and tools |
| --- | --- |
| Terminal and shell | WezTerm, Nushell, Bash, Zsh, Starship and Zoxide |
| Development tools | Git, ripgrep, fd-find, bat, eza, Node.js, Python, GitHub CLI, pnpm, Wrangler and uv |
| Coding agents | Claude Code, Codex, OpenCode, Qwen Code, Command Code, MiMo Code, Gemini CLI and Antigravity CLI |
| Provider profiles | 100MilionSeek via the local LiteLLM proxy (the default for every agent), Token Harbor, Openference, HCN Sec, TokenRouter and OrcaRouter, plus commands to return supported agents to official login. Every key lives in this repo under `secrets/` |
| MCP tooling | Context7, Playwright, Chrome DevTools, Serena, Brave Search and GitHub MCP servers. Local, keyless and always registered: `aegis-integrity` and `content-integrity` (plagiarism, AI-text and citation checks; see [docs/content-integrity.md](../../docs/content-integrity.md)). Key-gated rows switch on when their file exists (both agents): official Google Analytics 4 (`analytics-mcp`), Google Search Console (`mcp-gsc`), Exa, Tavily, Paper Search, Figma and Notion. The same manifests reach Claude Code, OpenCode and Claude Desktop (`scripts/install-desktop-mcp`) |
| Content integrity | AEGIS Integrity 3.7.2 (plagiarism/citations/AI-text, offline, AGPL-3.0); AI-text judgement, report explanations and `ask_100milionseek` are API calls to **100MilionSeek** (no model runs locally); cloned and seeded, started on demand: Noplag Engine (:8100), Plagcheck (:8000 API, :8501 UI), Veritext (:8300, native, no Docker) and SearXNG (:8180). Optional CPU classifiers (Desklib/Vanguard) only with `--with-local-models`. TextReuse (R), Binoculars, Fast-DetectGPT and Local AI Detector are documented, not installed — [docs/content-integrity.md](../../docs/content-integrity.md) |
| Claude Code plugins | `superpowers@claude-plugins-official`, installed from its marketplace |
| Agent skills | 349 skills fetched from 37 upstream repositories at install time and linked into `~/.agents/skills` and `~/.claude/skills` (plus 6 local skills); no skill files are committed. Includes the SEO/content pack: `seo-*` keyword research, `seo-pack-*` (claude-seo, 30 skills), the `openseo-*` (13), `bisibility-*` (20), `getcito-*` (30), `seomachine-*` (16), `opengsc-*` (8) and smaller open-source SEO packs, content writing, readability, Instagram and Remotion |
| SEO and content tools | `vale`, `lychee`, `siteone-crawler` (GitHub release binaries, no sudo), `lighthouse`, `unlighthouse`, `psi`, `linkinator`, `sdtt` (structured-data-testing-tool), `pa11y`, `html-validate`, and the claude-seo Python runtime in `~/.local/share/claude-seo` |
| Open-source SEO stack | Native daemons as systemd user services: Canonry (127.0.0.1:4100), Limelit (127.0.0.1:1515, through the LiteLLM routing proxy on 127.0.0.1:8899), OpenSERP (127.0.0.1:7000); CLIs `openserp`, `limelit`, `codoseo`, `seo` and `cnry`; five always-on MCP servers wired into both agents (`canonry`, `codoseo`, `openserp`, `limelit`, `seoskill`). Twelve Docker platforms (OpenSEO, CrawlSEO, RankMeFast, Bisibility, SerpBear, OpenGSC, SEOnaut, DispatchSEO, GetCito, KeywordPro, All-In-One, Elmo) are cloned and prepared by the SEO stack step; see [docs/open-source-seo-stack.md](../../docs/open-source-seo-stack.md) |
| Media and research tools | `ffmpeg`, `yt-dlp`, `imagemagick`, the `whisper-ctranslate2` speech-to-text CLI, and a research Python venv (`~/.local/share/hdf/research-venv`) with the libraries in [manifest/research-libs.txt](../../manifest/research-libs.txt) (now including `advertools`, `pytrends`, `textstat`, `waybackpy`, Google API clients) |
| Agent knowledge | Design, code, security and launch defaults every agent reads from `~/.config/hdf/knowledge/` |
| Interface | `hdf`, an interactive terminal menu for common setup and provider operations |
| Remote machine | `oracle`, one command to start, stop and restart the Oracle VM's desktop, terminal and ledger |

The full package list and installation commands are in [manifest/packages.tsv](../../manifest/packages.tsv). Availability depends on the machine, package sources and upstream installers. Desktop apps such as VS Code, Chrome, CopyQ and ksnip are **planned, not currently installed by this project**.
