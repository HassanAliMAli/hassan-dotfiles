# Agent skills

> Moved from the README. The short version is in the
> [README](../../README.md#what-you-get); this page is the full reference.
> The 349 skills fetched from 37 upstream repositories, and the knowledge pack.

Skills are reusable instruction bundles that agents load on demand. OpenCode,
Codex and other agents that follow the `agentskills.io` layout read
`~/.agents/skills`; Claude Code reads `~/.claude/skills`. This repo keeps one
copy of each skill and links it into **both** directories.

**No skill file is committed.** `manifest/skills.tsv` lists the 37 upstream
repositories; `scripts/install-skills` clones each one into `.skills-cache/`
(gitignored), copies its skill folders into `configs/agents/skills/` (also
gitignored) and regenerates `manifest/skill-links.tsv`. The bootstrap runs that
before the link step, so a fresh clone and an old checkout both get the latest
skills. A repository that cannot be reached falls back to its cached copy.

A row can add three optional columns after `exclude`: a `prefix` (group a pack,
e.g. `seo-pack-`), `extras` (paths copied once to `configs/agents/skill-assets/`
instead of into every skill: shared scripts, schema, data, a whole plugin pack)
and `rewrite` (point `${CLAUDE_PLUGIN_ROOT}` in the copied markdown at that
asset folder). `folder=new-id` in the `only` column renames one skill. The
claude-seo pack uses all three; its Python runtime is built after fetching by
`scripts/install-claude-seo` into `~/.local/share/claude-seo/.venv` (bootstrap
skills step), never inside the repo.

```bash
bash bootstrap.sh   # choose 4 for skills    # fetch the latest skills and regenerate the manifest
bash bootstrap.sh   # choose 2 for links     # link files, skills (both dirs) and knowledge
python3 scripts/install-skills --check     # verify the checkout, no network
python3 scripts/install-skills --offline   # reuse the cache, do not fetch
```

The bootstrap links skills as **directories** through
`link_apply_tree_manifest`, deliberately separate from the file-only
`links.tsv`: a skill is a folder of `SKILL.md`, references, scripts and data, and
it has to stay one directory. An existing real directory at the target is moved
aside to a timestamped backup, never merged.

To add a skill, add its upstream repository to `manifest/skills.tsv` (repo,
branch, subfolder, `dirs` or `root`, optional only-list and excludes) and run
`bash bootstrap.sh   # choose 4 for skills`. To change a single skill, edit it in the cache or
upstream and re-run; local edits inside `configs/agents/skills/` are overwritten
by the next fetch.

## Agent knowledge pack

`configs/knowledge/` holds the defaults every agent should apply without being
asked: design and code decisions, launch/login/design checklists, ready prompts,
and the MCPs that need a key. `manifest/links.tsv` links them to
`~/.config/hdf/knowledge/`, and the global instruction files
(`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`, all tracked
here) point at that one path.

| File | What it is |
| --- | --- |
| `AGENTS.md` | Entry point: authority order, global defaults, where skills/MCPs live |
| `decisions.md` | Design, code, research, security and business defaults |
| `playbook.md` | Pre-launch checks, auth audit, design and legal gates |
| `prompts.md` | Copy-paste prompts for dashboards, motion, video, docs and business |
| `MCP-MISSING.md` | Key-gated and CLI-only tooling, with exact commands |
| `rules.md` | Best-practices master: design, code, security, legal, video, SEO |
| `prompts-pack.md` | 76 master prompts in 13 sections (dashboards, video, docs, SEO, business) |
| `global-rules.md` | Universal one-liners in priority order (P0-P3) for Android, Windows, Linux, web, backend, CLI and trading |

Five slash commands live once in `configs/agents/commands/` and are linked to
BOTH agents — `~/.claude/commands/` (Claude Code) and
`~/.config/opencode/commands/` (OpenCode): `/anti-slop`, `/prelaunch`,
`/dashboard`, `/seo-article` and `/docs`. They point back at `rules.md` and
`prompts-pack.md`. `scripts/install-agent-commands` runs before the links step
and appends any missing link row for the two directories, so a new file in
`configs/agents/commands/` lands in both agents on the next `bootstrap.sh`.

## Claude Code and OpenCode, from one manifest

Both agents get the same setup from the same files, with no manual step:

| Thing | Claude Code | OpenCode | Declared in |
| --- | --- | --- | --- |
| Skills | `~/.claude/skills/` | `~/.agents/skills/` (compatibility path) | `manifest/skills.tsv` |
| MCP servers | `~/.claude.json` `mcpServers` | `~/.config/opencode/opencode.json` `mcp.servers` | `manifest/claude-mcp.tsv`, `manifest/mcp-optional.tsv` |
| Slash commands | `~/.claude/commands/` | `~/.config/opencode/commands/` | `configs/agents/commands/*.md` |
| Plugins | `claude plugin install` | `plugins` array in `opencode.json` | `manifest/claude-plugins.tsv`, `manifest/opencode-plugins.txt` |
| Knowledge | `~/.claude/CLAUDE.md` → `~/.config/hdf/knowledge/` | `~/.config/opencode/AGENTS.md` → same path | `configs/knowledge/` + `manifest/links.tsv` |

The MCP row is why `scripts/opencode-mcp` exists: OpenCode's entry shape
(`type: local`, `command` as an array, `environment`) differs from Claude's
(`type: stdio`, `command` as a string, `env`), so the helper converts one
manifest row for both. `{HOME}` becomes OpenCode's `{env:HOME}` so the tracked
`opencode.json` stays portable.

## What a fresh machine gets

`bootstrap.sh` installs every MCP server and links every skill with no extra
step, because both are declared in the repo:

| What | Declared in | Installed by |
| --- | --- | --- |
| MCP server binaries | `manifest/packages.tsv` (`context7-mcp`, `playwright-mcp`, `chrome-devtools-mcp`, `serena`, `brave-search-mcp-server`, `github-mcp-server`) | `scripts/install-mcp` / `scripts/install-github-mcp`, run by the packages step; installed at `latest` and re-run when `scripts/mcp-stale` sees a newer upstream release |
| MCP servers (both agents) | `manifest/claude-mcp.tsv` | `scripts/install-claude-mcp`, run by the mcp step; `claude mcp add-json --scope user` for Claude Code, and `scripts/opencode-mcp` writes the same row into OpenCode's `mcp.servers`; skipped when already registered |
| Key-gated MCP servers (both agents) | `manifest/mcp-optional.tsv` + `manifest/secrets.tsv` | `scripts/install-mcp-optional`, run by the mcp step; registers each row in BOTH Claude Code (`~/.claude.json`) and OpenCode (`~/.config/opencode/opencode.json` `mcp.servers`), and a server whose key file is missing is skipped |
| Slash commands | `configs/agents/commands/*.md` | `scripts/install-agent-commands --apply` runs before the links step and adds a link row for each file to `~/.claude/commands/` and `~/.config/opencode/commands/`; the links step creates them |
| Claude Code plugins | `manifest/claude-plugins.tsv` | `scripts/install-claude-plugins`, run by the mcp step; adds or refreshes the marketplace, installs each plugin and updates it to the latest published version |
| OpenCode plugins | `manifest/opencode-plugins.txt` | `scripts/install-opencode-plugins`, run by the mcp step; adds each manifest plugin to the `plugins` array in the tracked `opencode.json` (OpenCode resolves the package itself) |
| MCP binaries on `PATH` | `manifest/shims.tsv` | the shims step |
| Skills (349) | `manifest/skills.tsv` | `scripts/install-skills`, run by the skills step before linking; clones upstream into `.skills-cache/`, copies into `configs/agents/skills/`, then the links step symlinks both agent directories |
| Skill pack runtime | `manifest/skills.tsv` `extras` + `scripts/install-claude-seo` | the skills step, after fetching; builds the claude-seo virtualenv in `~/.local/share/claude-seo/.venv` once and rebuilds only when the pack's requirements or Python version change |
| Agent knowledge | `configs/knowledge/` + `manifest/links.tsv` | the links step |
| Agent configs | `manifest/links.tsv` | the links step |

Dependencies are ordered so this works from a bare machine: the packages step
first links `configs/shells/npmrc` to `~/.npmrc`, so `npm install -g` writes to
`~/.npm-global` instead of asking for `sudo`, and adds both `~/.npm-global/bin`
and `~/.local/bin` to `PATH` for the rest of the run. `nodejs` is installed from
NodeSource because Ubuntu's package ships `node` without `npm`. Packages run
before shims and links.

Nothing has to be prepared before a run: missing key files are created as empty
placeholders in `secrets/` and linked, and provider commands, MCP registration
and links all complete. What still needs your input is reported rather than
invented: fill in the keys you use (e.g. the Brave key that `brave-search` reads
via `BRAVE_API_KEY_FILE`), and authenticate provider logins when you use them.
Media and research tools are installed by the packages choice:

| Row | What it is | Installed with |
| --- | --- | --- |
| `ffmpeg` | video and audio cutting, encoding, frame extraction | apt |
| `yt-dlp` | downloading video and audio for editing and transcription | apt |
| `imagemagick` | image resize, crop, format conversion, thumbnails (`magick` / `convert`) | apt |
| `whisper` | speech-to-text CLI (`whisper-ctranslate2`, faster-whisper backend); downloads a model on first use | pipx |
| `research-python` | one venv at `~/.local/share/hdf/research-venv` with the libraries in [manifest/research-libs.txt](../../manifest/research-libs.txt) | `scripts/install-research-libs` (uv, else venv + pip) |

The research venv is deliberately outside the repo: it holds wheels, not
configuration. Check it with `bash scripts/install-research-libs --check`, refresh
it with `--upgrade`.

SEO and content tools are packages rows too, installed without sudo:

| Row | What it is | Installed with |
| --- | --- | --- |
| `vale` | prose linter (Google + Microsoft + write-good styles, config at `~/.config/vale/.vale.ini`) | GitHub release binary via `scripts/install-release-bin`, `~/.local/bin`; bootstrap runs `vale sync` once for the styles |
| `lychee` | fast link checker (broken links, redirects) | GitHub release binary |
| `siteone-crawler` | free desktop crawler (Screaming Frog alternative) | GitHub release binary |
| `lighthouse`, `unlighthouse`, `psi` | Core Web Vitals / performance audits (local, site-wide, PageSpeed Insights) | npm global |
| `linkinator`, `pa11y`, `html-validate`, `sdtt` | link crawl, accessibility, HTML lint, structured-data test | npm global |
| `analytics-mcp` | official Google Analytics 4 MCP server | pipx |
| `openserp`, `limelit`, `codoseo` | open-source SEO platforms: SERP search daemon, AI-search visibility daemon/CLI, SEO audit CLI with MCP | GitHub release binary via `scripts/install-release-bin`, `~/.local/bin` |
| `seo` (seoskill), `canonry` (`cnry`, `canonry-mcp`) | open-source SEO CLI + MCP server, and the Canonry AI-search CLI + MCP server | npm global |
| `docker`, `docker-compose` | runtime for the Docker SEO platforms (`manifest/seo-stack.tsv`) | apt |

Still not installed on the machine this was written on: `imagemagick` and
`docker` (apt rows in `packages.tsv`, need your sudo password once), `ollama`
and `blender` (not in the bootstrap — see
[MCP-MISSING.md](../../configs/knowledge/MCP-MISSING.md)). To add a missing row, run
`bash bootstrap.sh` and choose `3`.

If packages need `sudo`, bootstrap asks for the password once before the
packages step (in a terminal). Without a terminal — for example when the setup
is launched from a menu — it warns and apt rows fail individually; install
those packages from a terminal, or run `sudo -v` first, then rerun.

Skills are fetched on every bootstrap, so they follow upstream instead of a
snapshot in this repo. The fetch is shallow and sparse per repository, which
keeps it to roughly a minute on a cold cache and seconds afterwards.

Current set (349 skills from 37 repositories):

| Group | Count | Skills |
| --- | --- | --- |
| Cloudflare | 25 | Workers, Durable Objects, Sandbox, K2, Basin, Cloudflare One, Email, Turnstile, Artifacts, Flagship, PFP, `cf` CLI, Wrangler, `agents-sdk` |
| Design and UI | 8 | `design`, `design-system`, `ui-styling`, `ui-ux-pro-max`, `brand`, `banner-design`, `slides`, `awesome-design-md` |
| Motion and interaction | 23 | `apple-design`, `emil-design-eng`, `animate`, `gestures`, `choreograph`, `improve-animations`, `write-swift` … (emilkowalski/skills) |
| Marketing | 53 | `cro`, `seo-audit`, `copywriting`, `pricing`, `paywalls`, `cold-email`, `launch`, `marketing-council` … |
| Fundraising | 11 | `seed-deck`, `seed-investors`, `seed-model`, `seed-closer` … |
| Code discipline | 7 | `ponytail`, `ponytail-review`, `ponytail-debt`, `ponytail-task-to-pr` … |
| Craft | 10 | `taste-skill`, `impeccable`, `hallmark`, `humanizer`, `diagram-design`, `last30days`, `scrapling`, `graphify`, `openui`, `reverse-engineer-anything` |
| SEO depth (kostja94) | 32 | `seo-keyword-research`, `seo-keyword-clustering`, `seo-keyword-mapping`, `seo-content-optimization`, `seo-eeat-signals`, `seo-backlink-analysis`, `seo-internal-links`, `seo-core-web-vitals`, `seo-ai-traffic` … |
| SEO audit pack (claude-seo) | 30 | `seo-pack-seo-audit`, `seo-pack-seo-technical`, `seo-pack-seo-content`, `seo-pack-seo-schema`, `seo-pack-seo-local`, `seo-pack-seo-google`, `seo-pack-seo-geo`, `seo-pack-seo-cluster` … with a bundled Python runtime |
| SEO checks (jdevalk) | 5 | `content-seo`, `metadata-check`, `readability-check`, `static-seo`, `astro-seo` |
| Content production | 13 | `article-writing`, `content-production`, `content-creator`, `content-engine`, `brand-voice`, `deep-research`, `crosspost`, `market-research`, `aeo`, `content-humanizer`, `campaign-analytics`, `competitor-alternatives`, `launch-strategy` … |
| Open-source SEO platforms | 94 | `openseo-*` (every-app/open-seo, 13) · `bisibility-*` (20) · `getcito-*` (ai-search-guru/getcito, 30) · `seomachine-*` (TheCraigHewitt/seomachine, 16) · `opengsc-*` (fenjo26/OpenGSC, 8) · `canonry-*` (2) · `seoskill-*`, `codoseo-audit`, `dispatchseo-*`, `openserp-search`, `elmo-aeo` (1 each) |
| Instagram | 13 | `ig-audit`, `ig-caption`, `ig-carousel`, `ig-plan`, `ig-reel`, `ig-story`, `ig-viral` … |
| Video | 15 | `remotion-*` (14) and `remocn` |

Counts follow the upstream repositories and can grow between runs. Demo and
marketing media that a `SKILL.md` never loads is not copied: `taste-skill/docs`
and `last30days/assets` are excluded in `manifest/skills.tsv`.

Skills are third-party work and keep their upstream licenses. Nothing from them
is redistributed here: the files are fetched at install time, directly from each
author's repository. Review a skill before relying on it; the agent runs it with
your permissions.
