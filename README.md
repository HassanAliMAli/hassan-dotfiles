# Hassan Dotfiles

A personal, manifest-driven setup for an Ubuntu development machine. It brings together shell and terminal configuration, developer tools, coding agents, and provider switching in one repository.

> Designed for Ubuntu 26.04. Review the manifests and preview changes before applying them: managed configuration files are linked into your home directory, so edits to those links also edit this repository.

## What is included

| Area | Configuration and tools |
| --- | --- |
| Terminal and shell | WezTerm, Nushell, Bash, Zsh, Starship and Zoxide |
| Development tools | Git, ripgrep, fd-find, bat, eza, Node.js, Python, GitHub CLI, pnpm, Wrangler and uv |
| Coding agents | Claude Code, Codex, OpenCode, Qwen Code, Command Code, MiMo Code, Gemini CLI and Antigravity CLI |
| Provider profiles | Token Harbor, Openference, OpenRouter, HCN Sec, TokenRouter, 100MilionSeek and OrcaRouter, plus commands to return supported agents to official login. Every key lives in this repo under `secrets/` |
| MCP tooling | Context7, Playwright, Chrome DevTools, Serena, Brave Search and GitHub MCP servers; the shared-memory `apex-brain` server; Figma, Firecrawl, Notion and Perplexity when their keys exist |
| Claude Code plugins | `superpowers@claude-plugins-official`, installed from its marketplace |
| Agent skills | 137 skills fetched from 17 upstream repositories at install time and linked into `~/.agents/skills` and `~/.claude/skills`; no skill files are committed |
| Agent knowledge | Design, code, security and launch defaults every agent reads from `~/.config/hdf/knowledge/` |
| Interface | `hdf`, an interactive terminal menu for common setup and provider operations |
| Remote machine | `oracle`, one command to start, stop and restart the Oracle VM's desktop, terminal and ledger |

The full package list and installation commands are in [manifest/packages.tsv](manifest/packages.tsv). Availability depends on the machine, package sources and upstream installers. Desktop apps such as VS Code, Chrome, CopyQ and ksnip are **planned, not currently installed by this project**; see the [desktop apps plan](docs/superpowers/plans/2026-12-04-desktop-apps.md).

## Getting started

Clone the repository and preview the setup:

```bash
git clone https://github.com/HassanAliMAli/hassan-dotfiles.git
cd hassan-dotfiles
bash bootstrap.sh --dry-run --no-update
```

A full run first fast-forwards the checkout to the latest `main` (`--no-pull`
skips that), then fetches the latest third-party content: skills from their
upstream repositories, MCP servers at `latest`, the newest Claude plugins and the
newest LiteLLM release. Third-party packages are installed unpinned, so each run follows
upstream rather than freezing whatever was current when the repo was written. One tracked
exception remains: `configs/nushell/data/lazyvim-keymaps.json`, a snapshot of the LazyVim
keymap reference (see the source note in `configs/nushell/autoload/commands.nu`).

Review the [package](manifest/packages.tsv), [link](manifest/links.tsv), [upstream skill](manifest/skills.tsv), [shim](manifest/shims.tsv) and [secret](manifest/secrets.tsv) manifests. Then choose the steps you need:

```bash
# Install missing packages without updating installed ones
bash bootstrap.sh --packages --no-update

# Apply configuration links and available MCP shims
bash bootstrap.sh --links

# Register Claude Code's MCP servers: the always-on set, then key-gated ones
bash bootstrap.sh --mcp

# Fetch the latest skills from their upstream repositories
bash bootstrap.sh --skills

# Install, enable and health-check the LiteLLM proxy for Claude
bash bootstrap.sh --services
```

A full `bash bootstrap.sh` runs every step: the checkout update, package checks, secret migration, skills fetch, links, Codex config seeding, provider commands and saved provider selections, and the LiteLLM proxy service. It can offer updates; use `--no-update` to install missing tools only. Existing link targets are backed up by default; `--no-backup` removes them instead, so use it only deliberately.

Nothing has to exist before the first run. Any key file missing from `secrets/` is created as an **empty placeholder** (mode 600) with its `~/.config/secrets` symlink, so every script finds its path and no step has to guess; an empty file simply means "not configured yet". Add a key later by editing that file and re-running `bash bootstrap.sh`. The one key the bootstrap writes itself is `litellm.key`.

Installation commands may require `sudo`, network access, npm or existing package sources. The bootstrap reports individual failures in its summary. Inspect the output before relying on the setup.

### Terminal menu

On Ubuntu, open the project folder and double-click **Start Setup.desktop**. If your file manager asks, allow it to launch; some desktops require you to mark the launcher as trusted first. The project folder must remain in place while setup runs. A terminal opens and offers to install `whiptail` using `sudo` if it is missing. Internet access and an administrator password may be required.

Choose **Run complete setup** in the menu to install missing tools and apply the configuration. You can also launch the same menu from a terminal, even before applying links:

```bash
bash bin/hdf
```

After applying links, ensure `~/.local/bin` is on your `PATH` and use:

```bash
hdf
```

The menu can preview setup, apply links, manage packages, inspect key presence, install and start the LiteLLM proxy, select and apply providers, add an API provider, regenerate provider commands, return one agent or every agent to official login, and restore supported agents to official login. It is a terminal interface, not a graphical desktop app.

## API keys

Every key lives inside this repository, in `secrets/`, and is never committed:
`.gitignore` keeps only the README and one `<name>.key.example` per provider. The
familiar path `~/.config/secrets/<name>.key` keeps working through a relative
symlink that `bootstrap.sh` maintains, so scripts, manifests and agent configs
need no change.

```bash
bash bootstrap.sh                        # creates empty placeholders in secrets/, links everything
${EDITOR:-nano} secrets/openrouter.key   # paste the key: one line, no quotes
bash bootstrap.sh                        # re-run: picks up the new key, starts the proxy if ready
```

`bootstrap.sh` creates any missing `<name>.key` as an empty 600 placeholder (plus
its `~/.config/secrets` symlink), so a fresh clone runs cleanly before any key
exists — an empty file just means "not configured yet". See
[secrets/README.md](secrets/README.md) for the step-by-step guide and the
table of which key each provider and MCP server reads. `litellm.key` is generated
locally by the LiteLLM installer; do not create it by hand. A missing key is a
warning, never a failed bootstrap: only the features that need it are skipped
(optional MCP servers, provider switching, and starting the LiteLLM proxy).
Provider pricing, model availability and account eligibility can change.
Openference may require an eligible plan or credit balance even for a model
labelled free.

## Agent skills

Skills are reusable instruction bundles that agents load on demand. OpenCode,
Codex and other agents that follow the `agentskills.io` layout read
`~/.agents/skills`; Claude Code reads `~/.claude/skills`. This repo keeps one
copy of each skill and links it into **both** directories.

**No skill file is committed.** `manifest/skills.tsv` lists the 17 upstream
repositories; `scripts/install-skills` clones each one into `.skills-cache/`
(gitignored), copies its skill folders into `configs/agents/skills/` (also
gitignored) and regenerates `manifest/skill-links.tsv`. The bootstrap runs that
before the link step, so a fresh clone and an old checkout both get the latest
skills. A repository that cannot be reached falls back to its cached copy.

```bash
bash bootstrap.sh --skills    # fetch the latest skills and regenerate the manifest
bash bootstrap.sh --links     # link files, skills (both dirs) and knowledge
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
`bash bootstrap.sh --skills`. To change a single skill, edit it in the cache or
upstream and re-run; local edits inside `configs/agents/skills/` are overwritten
by the next fetch.

### Agent knowledge pack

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

Five slash commands live in `configs/agents/claude/commands/` and are linked to
`~/.claude/commands/`: `/anti-slop`, `/prelaunch`, `/dashboard`, `/seo-article`
and `/docs`. They point back at `rules.md` and `prompts-pack.md`.

### What a fresh machine gets

`bootstrap.sh` installs every MCP server and links every skill with no extra
step, because both are declared in the repo:

| What | Declared in | Installed by |
| --- | --- | --- |
| MCP server binaries | `manifest/packages.tsv` (`context7-mcp`, `playwright-mcp`, `chrome-devtools-mcp`, `serena`, `brave-search-mcp-server`, `github-mcp-server`) | `scripts/install-mcp` / `scripts/install-github-mcp`, run by the packages step; installed at `latest` and re-run when `scripts/mcp-stale` sees a newer upstream release |
| MCP servers in Claude Code | `manifest/claude-mcp.tsv` | `scripts/install-claude-mcp`, run by the mcp step; `claude mcp add-json --scope user` for each row, skipped when already registered |
| Key-gated MCP servers | `manifest/mcp-optional.tsv` + `manifest/secrets.tsv` | `scripts/install-mcp-optional`, run by the mcp step; a server whose key file is missing is skipped |
| Claude Code plugins | `manifest/claude-plugins.tsv` | `scripts/install-claude-plugins`, run by the mcp step; adds or refreshes the marketplace, installs each plugin and updates it to the latest published version |
| MCP binaries on `PATH` | `manifest/shims.tsv` | the shims step |
| Skills (137) | `manifest/skills.tsv` | `scripts/install-skills`, run by the skills step before linking; clones upstream into `.skills-cache/`, copies into `configs/agents/skills/`, then the links step symlinks both agent directories |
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
The shared memory checkout is external too: `apex-brain` runs through the
`apex-brain-mcp` shim, which starts the server from `~/Desktop/Second_Brain`
(override with `APEX_BRAIN_PROJECT`); that repository is private, so clone it
before relying on the shared memory. Without it the other agents still work and
that one server reports a clear error instead of starting.

Not installed by default, because they are not in `manifest/packages.tsv`: the
media and document tools that the knowledge files mention (`ffmpeg`, `yt-dlp`,
`whisper`, `pandoc`, `imagemagick`, `vale`, `docker`, `ollama`, `blender`) and
the Python libraries used by research scripts. Add a row to `packages.tsv` when
a machine needs one, then run `bash bootstrap.sh --packages`.

`bootstrap.sh` with no flags runs the providers step too: it regenerates the
provider commands, writes `~/.config/hdf/providers.map` (key paths, never key
values) and applies any saved selections. With no keys yet this still succeeds;
the commands simply refuse to switch until the key file is non-empty. The
LiteLLM proxy is skipped with a warning (unit disabled) until the Token Harbor
and 100MilionSeek key files are filled in, then the next run starts it.

If packages need `sudo`, bootstrap asks for the password once before the
packages step (in a terminal). Without a terminal — for example when the setup
is launched from a menu — it warns and apt rows fail individually; install
those packages from a terminal, or run `sudo -v` first, then rerun.

Skills are fetched on every bootstrap, so they follow upstream instead of a
snapshot in this repo. The fetch is shallow and sparse per repository, which
keeps it to roughly a minute on a cold cache and seconds afterwards.

Current set (137 skills from 17 repositories):

| Group | Count | Skills |
| --- | --- | --- |
| Cloudflare | 25 | Workers, Durable Objects, Sandbox, K2, Basin, Cloudflare One, Email, Turnstile, Artifacts, Flagship, PFP, `cf` CLI, Wrangler, `agents-sdk` |
| Design and UI | 8 | `design`, `design-system`, `ui-styling`, `ui-ux-pro-max`, `brand`, `banner-design`, `slides`, `awesome-design-md` |
| Motion and interaction | 23 | `apple-design`, `emil-design-eng`, `animate`, `gestures`, `choreograph`, `improve-animations`, `write-swift` … (emilkowalski/skills) |
| Marketing | 53 | `cro`, `seo-audit`, `copywriting`, `pricing`, `paywalls`, `cold-email`, `launch`, `marketing-council` … |
| Fundraising | 11 | `seed-deck`, `seed-investors`, `seed-model`, `seed-closer` … |
| Code discipline | 7 | `ponytail`, `ponytail-review`, `ponytail-debt`, `ponytail-task-to-pr` … |
| Craft | 10 | `taste-skill`, `impeccable`, `hallmark`, `humanizer`, `diagram-design`, `last30days`, `scrapling`, `graphify`, `openui`, `reverse-engineer-anything` |

Counts follow the upstream repositories and can grow between runs. Demo and
marketing media that a `SKILL.md` never loads is not copied: `taste-skill/docs`
and `last30days/assets` are excluded in `manifest/skills.tsv`.

Skills are third-party work and keep their upstream licenses. Nothing from them
is redistributed here: the files are fetched at install time, directly from each
author's repository. Review a skill before relying on it; the agent runs it with
your permissions.

## Provider switching

Provider commands are generated from `providers/catalog.toml`. Each `<provider>-<agent>` command updates the persistent settings used by the next session; it does not launch the agent:

```bash
openference-claude
claude

openrouter-codex
codex
```

The pattern exists for `claude`, `codex`, `opencode`, `qwen`, `mimo` and `commandcode` with every catalog provider. HCN Sec reads `codecraf.key`; the other providers use `<provider>.key`. These commands change live user settings, preserve unrelated settings and make private backups. Restart an existing session to pick up changes. `openai-codex` selects the built-in OpenAI provider and still requires OpenAI authentication.

Provider keys are loaded from `~/.config/hdf/providers.map`, which `scripts/providers sync` writes with mode 600. Both POSIX shells and Nushell read it at startup and never overwrite a value already set in the environment. That map is how Qwen gets the `envKey` it needs after, for example, `tokenrouter-qwen`, without exporting the key separately.

OpenCode is deliberately opt-in: `providers attach` defaults to Codex, Qwen, MiMo and Command Code, and `<provider>-opencode` is generated but only changes OpenCode when you run it. `official-all` still resets OpenCode for backward compatibility; `default-all` does not.

TokenRouter defaults to `anthropic/claude-sonnet-4.6` for Claude Code and `deepseek/deepseek-v4.1-flash-1017-free` for other agents. The Claude model requires account access; it was not listed by the checked account. Model availability and charges depend on your account. For Codex and other agents, validate compatibility and account access before relying on the selected model.

Switch commands also write `~/.codex/<provider>.config.toml`, so `codex --profile <provider>` launches that provider without changing the active model. `providers attach` writes those profiles without selecting one. The older one-shot wrappers remain:

```bash
or-codex       # OpenRouter profile
hcnsec-codex   # HCN Sec profile
tr-codex       # TokenRouter profile
```

Codex 0.173 only supports `wire_api = "responses"`; a provider that exposes
only Chat Completions will reject Codex requests even when its model list is
valid. The profile files are syntactically valid, but no live Codex inference
was sent.

For OpenCode, you can also use a launch-specific profile and select a model in the application:

```bash
of-opencode   # Openference
# or: or-opencode / th-opencode
```

Run `/models` in OpenCode to choose a model; use `/connect` to add a provider when needed. The launch-specific wrappers are distinct from the persistent `openference-opencode` and `openrouter-opencode` switch commands.

The tracked defaults currently name `DeepSeek-V4.1-Flash-1017-Free` for Openference, `recursive/flint-v1.1:free` for OpenRouter, `deepseek-v4.1-flash:free` for Token Harbor, `DeepSeek-V4.1-Flash` for HCN Sec and `deepseek/deepseek-v4.1-flash-1017-free` for TokenRouter. OrcaRouter uses `deepseek/deepseek-v4.1-flash-1214-free` for OpenAI-protocol agents and `z-ai/glm-5.3-flash-free` for Claude Code, both Anthropic-protocol models; its free tier returned `429 free_rate_limited` (`err_free_access_denied`) for the checked account until it links an established GitHub account or adds credits, and the paid models returned `402 insufficient_user_quota`. Confirm the model and account access with the provider before use. Provider settings and agent compatibility have **not** been verified by a successful live inference request.

### Provider catalog and saved selections

`providers/catalog.toml` is the source of truth for provider commands, models and key names. Add or update a provider with the interactive wizard:

```bash
python3 scripts/providers add
# or supply values directly:
python3 scripts/providers add --id demo --name Demo --openai-base-url https://demo.example/v1 --model demo-model --yes
```

The wizard validates every field, keeps existing catalog order, adds the key file to `manifest/secrets.tsv`, regenerates commands and definitions, and prints the key path and next steps. `--dry-run` shows a diff and writes nothing. Check connectivity without printing the key:

```bash
python3 scripts/providers test demo
python3 scripts/providers sync --apply
```

For repeatable setup, manage saved selections separately:

```bash
python3 scripts/providers list
python3 scripts/providers set claude openference
python3 scripts/providers apply --dry-run
python3 scripts/providers apply

# Predefine every catalog provider for the multi-provider agents
python3 scripts/providers attach --dry-run
python3 scripts/providers attach
```

`attach` defines providers for Codex, Qwen, MiMo and Command Code without changing their active model; name OpenCode explicitly (`--agents codex,opencode`) to include it. `add-all` remains available as a deprecated alias. The registry supports Claude Code, Codex, OpenCode, Qwen, MiMo and Command Code; `none` leaves an agent unchanged. Direct switch commands do not update registry selections. `bash bootstrap.sh --providers` regenerates commands, defines every catalog provider for the default agents, then applies the saved selections. Gemini is not provider-switched by this registry.

## Return to official login

```bash
default-all              # all supported agents except OpenCode
default-codex            # just one agent
default-opencode         # OpenCode is always explicit
official-all             # legacy alias that also resets OpenCode
official-agent claude    # legacy single-agent alias
```

`default-all` clears known third-party defaults without touching OpenCode; pass `--include-opencode` or run `default-opencode` to include it. Single-agent options include `claude`, `codex`, `opencode`, `qwen`, `commandcode`, `mimo` and `gemini`; Gemini is inspected but left unchanged. The reset backs up changed files and preserves keys, credentials, sessions, custom provider definitions and unrelated settings. Review its output, restart the agent and complete its official sign-in flow. For OpenCode use `/connect` and `/models`; for Qwen use `/auth`.

Environment variables or project and managed settings can still override global settings. The reset reports relevant environment variable names; start a clean terminal or unset overrides as needed. Claude Desktop has separate settings and is not reset by these commands.

## Oracle VM control

`oracle` drives the Oracle Cloud VM's services from any machine that has this
repo. One command, subcommands, no SSH aliases:

```bash
oracle status                  # table of every unit and session
oracle open desktop            # start + enable the GUI desktop and MT5
oracle close desktop           # stop + disable the same five units
oracle restart desktop         # bounce the group
oracle open terminal           # create the persistent tmux workspace
oracle close terminal          # kill it
oracle open all                # desktop + terminal + ledger
oracle close all               # everything in this setup
oracle logs ledger -n 50       # recent journal lines per unit
oracle provision --dry-run     # report drift between this repo and the VM
```

| Target | Resources |
| --- | --- |
| `desktop` | `mt5-xvfb`, `desktop-session`, `mt5-vnc`, `mt5-novnc`, `mt5-terminal` |
| `terminal` | persistent tmux session `oracle` |
| `ledger` | `market-ledger` |
| `all` | all three, in that order |

The target map is `manifest/oracle.tsv`; edit it to add a unit or a target.
`all` is computed, so a new target is picked up automatically.

Set it up once:

```bash
bash bootstrap.sh --oracle
```

That writes `~/.config/hdf/oracle.conf` (mode 600) and probes reachability. An
unreachable VM never fails the bootstrap, so this is safe on a fresh laptop.

```sh
ORACLE_HOST=hassan-cloud-system          # tailnet MagicDNS name
ORACLE_USER=ubuntu
ORACLE_IDENTITY=$HOME/Desktop/private-key.key
ORACLE_FALLBACK_IP=140.245.37.253        # used when the tailnet is down
ORACLE_TIMEOUT=15
ORACLE_SETTLE=25
```

`ORACLE_HOST`, `ORACLE_FALLBACK_IP`, `ORACLE_USER` and `ORACLE_TIMEOUT` can also
be set in the environment for one invocation; the environment wins over the file.

What it will not do:

- **Touch SSH or Tailscale.** `tailscaled`, `fail2ban`, `ssh` and port 22 are
  protected. The script refuses a manifest row naming them and exits before
  running anything, because blocking those removes the only way back in.
- **Delete firewall rules.** `close` leaves the tailnet rules for 6080 and 8000
  in place; a stopped process cannot listen, so the port is closed anyway and
  `open` stays idempotent.
- **Stop being reachable when you close `terminal`.** `terminal` means the tmux
  workspace, not network access.

`close` runs `systemctl disable --now`, so the machine stays closed across a
reboot; `open` re-enables. Every systemd call is `--no-block` and the command
then waits for the whole group in one round trip, because `desktop-session`
(XFCE under `dbus-launch`) ignores `SIGTERM` and systemd's default 90-second
stop timeout would otherwise stall a six-unit group for minutes.

On the VM, that same behaviour needs one drop-in so the stop is prompt:

```ini
# /etc/systemd/system/desktop-session.service.d/timeout.conf
[Service]
TimeoutStopSec=10
KillMode=mixed
```

Apply it once after building the VM; without it `close` and `restart` still work
but warn that not every unit settled within `ORACLE_SETTLE`.

### Tracked VM config: `oracle provision`

The units and helper scripts above are the VM's *behaviour*, so they live in this
repo rather than only on the machine:

```
manifest/vm.tsv                       source -> remote path, mode, owner, note
configs/vm/systemd/*.service          the six units
configs/vm/systemd/*.service.d/       the timeout and cgroup drop-ins
configs/vm/home/*.sh                  desktop-session.sh, novnc.sh
configs/vm/home/.config/xfce4/        panel layout, helpers.rc
configs/vm/home/.config/mimeapps.list default handlers
configs/vm/usr/local/bin/brave        Brave launcher
configs/vm/usr/share/                 Brave menu entry and XFCE helper
```

Writable roots: `/etc/systemd/system`, `/home/ubuntu`, `/usr/local/bin`,
`/usr/share/applications`, `/usr/share/xfce4/helpers`. A manifest row pointing
anywhere else is rejected at load time.

`oracle provision` compares the VM against those files and reports one state per
row:

| State | Meaning |
| --- | --- |
| `same` | bytes match; nothing to do |
| `differs` | file exists but differs; the unified diff is printed |
| `absent` | file missing on the VM; `--yes` creates it |
| `orphan` | file on the VM in a managed root that the manifest does not name |

```bash
oracle provision                  # report only, exit 1 if anything is not `same`
oracle provision --dry-run        # same report, writes nothing, still reads the VM
oracle provision --yes            # write the differing/absent rows
```

Limits that are deliberate:

- **Never deletes.** An `orphan` is printed and left alone; a VM legitimately
  runs units this repo does not own, and nothing acts on that list.
- **Never restarts.** `--yes` runs `systemctl daemon-reload` once, if a unit was
  written. New config takes effect on the unit's next start, so a push cannot
  interrupt a running MT5 session.
- **Writes atomically.** Each file goes to a temp file in the same directory,
  gets its mode and owner, then is renamed into place, so a dropped connection
  leaves the old unit intact instead of a half-written one.
- **Untracked on purpose.** `~/.vnc/passwd` (a secret) and `/opt/market-ledger`
  (application state, not configuration) are not in the manifest.
- **Untracked installer output.** `/usr/local/bin` and `/usr/share/applications`
  are not scanned for orphans: every package and installer drops files there,
  and those rows would bury the six that matter.

### Desktop notes

Four things about this desktop are not obvious, and each cost real time to find:

- **The session is a real logind session.** `desktop-session.service` carries
  `PAMName=login`, so `pam_systemd` exports `XDG_RUNTIME_DIR`, `XDG_SESSION_ID`
  and a `DBUS_SESSION_BUS_ADDRESS` that points at the systemd user bus.
  `desktop-session.sh` execs `startxfce4` on that bus and falls back to
  `dbus-launch` only when there is none, logging the fact, because that branch
  means portals, polkit and snap apps are degraded.
- **A stop has to clear the session scope itself.** PAM puts the session's
  processes in `user.slice/user-1001.slice/session-<id>.scope`, which is not
  inside this unit's cgroup, so `systemctl stop` leaves xfwm4, the panel,
  Thunar, ssh-agent and xiccd alive there and logind keeps the session in
  `State=closing`. `desktop-session-stop.sh` (run as root via the unit's `+`
  prefix, because `cgroup.kill` is root-only) reads the id the session recorded
  in `/run/desktop-session/session-id` and clears that scope. Without it every
  restart leaks a session and its processes.
- **App search is the Whisker Menu** (`xfce4-whiskermenu-plugin`), panel plugin
  15, left of the Applications menu. Without it the panel has only
  `applicationsmenu`, which has no search field. `Super+Space` also opens it.
- **Brave runs from the official arm64 tarball, not the snap.** The snap could
  not start before the session fix: snapd refused to create
  `snap.brave.brave`'s own scope ("is not a snap cgroup for tag
  snap.brave.brave") because the desktop ran in an undelegated system cgroup.
  The tarball build has no such requirement and is checksum-verified, so it
  stays. Its launcher is `/usr/local/bin/brave`, which passes `--no-sandbox`
  because the user-namespace sandbox is unavailable in this nested VM.

**Packages the session needs and the manifest cannot express** (`vm.tsv` tracks
files, not packages): `xdg-desktop-portal`, `xdg-desktop-portal-gtk` for file
pickers and "Open with", `xfce-polkit` for privilege prompts, `pkexec` for the
polkit client. `xfce-polkit` is preferred over `mate-polkit`'s agent, which
cannot register here because it requires `org.gnome.SessionManager`; the mate
agent is hidden by `~/.config/autostart/polkit-mate-authentication-agent-1.desktop`.

**No audio and no 3D, by design.** The instance has no sound card
(`/proc/asound/cards` is empty) and its `Virtio 1.0 GPU` has no 3D engine
(`glxinfo`: `llvmpipe`, `Accelerated: no`). `snd-dummy` would make a card appear
that only ever produces silence, which is worse than an honest absence. VNC
carries no audio either. See the architecture spec for the full reasoning.

`bash bootstrap.sh --oracle` runs the provision step after the reachability
probe, so a working laptop brings a rebuilt VM to the expected state in one
command. Drift is reported as a warning and never fails the bootstrap.


`hdf` has the same actions under its **oracle** entry.

## LiteLLM proxy

One loopback LiteLLM instance on `127.0.0.1:8787` serves both Claude clients:

| Client | Alias | Upstream |
| --- | --- | --- |
| Claude Desktop (3P gateway) | `claude-sonnet-5` | Token Harbor, native Anthropic API |
| Claude Code | `claude-100milionseek` | 100MilionSeek, bridged from its OpenAI API |

It replaces the hand-written `claude-proxy.py` that used to serve Desktop alone. The config lives in `configs/litellm/config.yaml`; adding a provider is one `model_list` entry plus one key read in `configs/litellm/run-proxy.sh`.

Requests must carry the local master key `~/.config/secrets/litellm.key`, which the installer generates on first run. That key is the proxy's own password; the upstream provider keys stay in their own files and are never the proxy credential. On a new machine, after applying links and adding the Token Harbor and 100MilionSeek keys:

```bash
bash bootstrap.sh --services
# or directly: scripts/install-litellm-proxy
```

The installer generates the key if needed, removes the retired `tokenharbor-claude-proxy.service` and its files, points Claude Desktop's `inferenceCredentialHelper` at `~/.config/litellm/key-helper.sh` (backing the 3P config up first, and changing no other field), enables and restarts the unit, tries `loginctl enable-linger` so it starts at boot without a login, then waits for `/health/liveliness` and makes one authenticated model call. If linger is refused by polkit, the service still starts after login; the installer prints a warning instead of failing. A full `bash bootstrap.sh` runs the same step. `--dry-run` and `--no-linger` are available.

Claude Code reaches it through the `milionseek-claude` command, which writes `apiKeyHelper` and `ANTHROPIC_BASE_URL` into `~/.claude/settings.json`. Run it once on a new machine, after `bootstrap.sh --services`:

```bash
milionseek-claude      # then start a new claude session
```

That command needs `litellm.key`, which the installer generates, so run it after the installer, not before. Check the proxy with:

```bash
systemctl --user status litellm-proxy.service
journalctl --user -u litellm-proxy.service -f
curl -s http://127.0.0.1:8787/health/liveliness
```

LiteLLM starts in roughly 13–20 seconds. The launcher reads both upstream key files at start and exits with the file name if either is missing or empty, so with one provider's key absent nothing answers on the port. The installer checks both before enabling, prints a `[warn]` that names the empty file and leaves the unit disabled instead of starting a crash loop; add the key and rerun `bootstrap.sh` and it starts. Desktop's third-party inference settings and official account login are managed separately. See the [Token Harbor notes](configs/tokenharbor/README.md) for the Desktop profile details; those notes include historical machine-specific state, so verify it against your installation.

## Repository layout

```text
bin/        Terminal menu
bootstrap.sh  Setup entry point
configs/    Shell, terminal, agent and provider configurations
configs/knowledge/  Design, code and launch defaults every agent reads
lib/        Bootstrap helpers
manifest/   Packages, links, shims, upstream skill repositories and expected secret paths
providers/  Provider catalog and saved agent selections
scripts/    Provider, Codex rendering, skill fetching and MCP installation tools
docs/       Design documents and implementation plans
secrets/    Every API key for this machine (gitignored) plus the .example templates
```

Codex's `config.toml` is rendered rather than linked because Codex can append runtime sections. A full bootstrap or `--providers` seeds a missing config but leaves an existing file alone. `python3 scripts/render-codex --force` replaces it after a backup; use that only intentionally.

Run `bash bootstrap.sh --help` for the complete option list. The [Openference notes](configs/openference/README.md), [HCN Sec notes](configs/hcnsec/README.md), [TokenRouter notes](configs/tokenrouter/README.md) and [Token Harbor notes](configs/tokenharbor/README.md) contain provider details; the Token Harbor notes include historical machine-specific state, so verify it against your installation.
