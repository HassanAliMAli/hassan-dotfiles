# hassan-dot-files — Design

Date: 2026-12-02
Status: Draft (pending human approval); Claude proxy superseded 2026-12-17

> **Status: superseded** by `docs/superpowers/specs/2026-12-17-litellm-proxy-for-claude-design.md` for the Claude proxy; the rest of this document is historical.

## Intent

A single version-controlled repository that is the source of truth for all of
Hassan's hand-authored configuration: terminal (WezTerm), shells (Nushell,
Bash, Zsh), and AI coding agents (Claude Code, Codex, Qwen Code, Command Code,
OpenCode, MiMo Code, Gemini CLI). Live locations are reached through symlinks
into the repo. A `bootstrap.sh` turns a bare Ubuntu machine into this exact
setup: installs missing tools, updates outdated ones, skips everything else,
creates the symlinks, and generates agent provider configuration — without ever
storing API keys.

## Why

- **Reproducibility** — one command on a new device reproduces the setup.
- **Single source of truth** — edit in one place; the live copy is a symlink.
- **Version control** — full history, diff, and rollback for every config.
- **No secrets in git** — keys stay in `~/.config/secrets/` and are only
  referenced by path or helper.

## Goals

- G1. The repo holds only hand-authored configs, keybindings/shortcuts, and
  custom settings — never app state, cache, history, sessions, or auth tokens.
- G2. Every managed file reaches its live path through a **per-file symlink**,
  so files an app writes to are never clobbered.
- G3. `bootstrap.sh` is idempotent and safe to re-run: install missing tools,
  update outdated ones, skip the rest.
- G4. Adding an API provider in one place wires it into every agent that
  supports it.
- G5. Zero secrets committed; keys are referenced only (helper path / file path
  / env var name).
- G6. Existing `~/dotfiles` content (WezTerm, Nushell) is preserved and
  absorbed, not retyped.
- G7. A light terminal UI (`hdf`) gives the same engine a menu-driven
  interface for non-technical use, with no heavy dependency.

## Non-goals

- App state, caches, histories, sessions, browser profiles, GNOME/dconf state,
  Obsidian vaults, shell history databases.
- Encrypted secret vaults (SOPS + age / git-crypt) — deferred; interface
  reserved (see Provider / Secrets).
- External secret managers (Bitwarden / 1Password / `pass`).
- macOS or non-Ubuntu distros. The design keeps them possible; only Ubuntu
  26.04 is targeted now.
- Managing the secret key values themselves.
- A browser/web GUI or a packaged desktop app (Tauri/Electron). The TUI is the
  light interface; these are deferred and out of scope.

## Anti-goals (a failure even if it technically works)

- Breaking an app by symlinking a directory it writes state into.
- Committing any key or token.
- Overwriting a live config the user edited without a backup.
- `bootstrap.sh` running a system-wide `apt upgrade` unasked.

## Constraints

- Ubuntu 26.04; login shell is Bash; WezTerm launches Nushell.
- Prefer no new runtime dependency beyond `git` + POSIX/bash + coreutils; the
  provider renderer may use the preinstalled Python 3 standard library. Any
  tool the bootstrap installs is a tool the user actually uses.
- Keys live in `~/.config/secrets/*.key` (mode `600`), referenced through the
  patterns already in use: `apiKeyHelper`, Codex `auth.command`, Command Code
  `!command`, OpenCode `{file:...}` placeholders, and env var names.
- Established live config paths must be respected (see Managed Set).

## Approaches

Three whole approaches were considered for how the project is built.

**A. Self-contained: declarative manifest + bash bootstrap (chosen).**
Topic-wise `configs/`, a small `manifest/` (which file links where; which
packages), and `bootstrap.sh` that handles packages, then per-file symlinks,
then provider rendering.
*Pros:* no new dependency; full per-file control; provider generation is
natural; secrets stay references. *Cons:* we own the idempotency/update logic.

**B. GNU Stow + bash bootstrap.** Stow creates the symlinks; bash handles
packages and providers. *Pros:* standard link engine, less custom code.
*Cons:* adds a tool dependency; less control over per-file vs directory
folding; a bootstrap is still required anyway.

**C. chezmoi.** A full dotfile framework. *Pros:* idempotent apply, templates,
diff, secret-manager plugins. *Cons:* copy-based by default (symlinks need the
`symlink_` prefix), heavier abstraction, a new binary, and it fights the
user's explicit "symlink only" requirement.

**Decision: A.** It is the lightest option, matches the symlink model exactly,
and makes provider attachment a first-class, same-repo concern.

## Design

### Repo layout

```text
hassan-dot-files/
├── bootstrap.sh                 # entrypoint: detect OS, run steps, summary
├── lib/
│   ├── log.sh                   # colored logging, levels
│   ├── pkg.sh                   # install / update / skip engine
│   └── link.sh                  # symlink engine (backup + apply)
├── manifest/
│   ├── packages.tsv             # name | check | install | update | kind
│   └── links.tsv                # source (repo-relative) | target (home-relative)
├── configs/
│   ├── wezterm/wezterm.lua
│   ├── nushell/{config.nu, env.nu, autoload/…, data/…}
│   ├── shells/{bashrc, zshrc, zshenv, profile}
│   ├── git/gitconfig
│   ├── starship/starship.toml
│   ├── tokenharbor/{env.sh, key-helper.sh, claude-settings.json}
│   └── agents/
│       ├── claude/settings.json
│       ├── codex/config.toml
│       ├── opencode/opencode.json
│       ├── qwen/settings.json
│       ├── commandcode/{config.json, providers.json}
│       ├── mimo/…
│       └── gemini/settings.json
├── providers/                   # one file per provider (no keys)
│   ├── tokenharbor.toml
│   ├── codecraf.toml
│   ├── agents.toml              # single selection: agent -> default provider
│   └── …
├── scripts/providers            # provider registry -> per-agent config (Python 3)
├── bin/hdf                      # TUI entrypoint (Phase 2)
├── ui/                          # TUI screens/menus (whiptail)
├── secrets/README.md            # which *.key files to create; contains no keys
└── docs/superpowers/specs/…     # design docs
```

### Repo acquisition, path, and portability

- The repo is obtained by `git clone` to any path; the user then runs
  `bootstrap.sh` from inside it. Bootstrap does **not** clone itself.
- The repo root is **derived from the script's own location**
  (`cd "$(dirname "$0")" && pwd`), not hardcoded. The suggested home
  `~/Desktop/coding/hassan-dot-files` is just where this user keeps it.
- Symlinks are **relative** (computed from the target's directory to the
  source file), so a repo that moves with `$HOME` keeps working even if the
  username changes.
- **No absolute `$HOME` paths in tracked files.** Helpers and MCP binaries are
  referenced by bare command name through `~/.local/bin` shims the repo
  manages. Where a tool truly needs a path, an env placeholder
  (`{env:...}` / `{file:...}` / `$HOME`) is used instead of a literal path.
  This is what keeps `link`-classified files portable across devices.

### Symlink engine — `lib/link.sh` + `manifest/links.tsv`

`links.tsv` is tab-separated: `source` (repo-relative) and `target`
(home-relative, `~` expanded). For each row:

1. Create the target's parent directory if missing.
2. If the target exists and is **not** a symlink → back it up to
   `<target>.bak.<YYYYmmdd-HHMMSS>` (unless `--no-backup`).
3. Create or replace the symlink with a **relative** path into the repo.
4. If it is already the correct symlink → skip.

Flags: `--dry-run` prints actions without changing anything.

### Package engine — `lib/pkg.sh` + `manifest/packages.tsv`

Columns: `name | check_cmd | install_cmd | update_cmd | kind`.

Per package: run `check_cmd`. If absent → run `install_cmd`. If present → run
`update_cmd` only when the tool is **stale** and updates are enabled.

Outdated detection by `kind`:

- `apt` — compare installed vs candidate version (`apt-get -s install`).
- `npm-global` — `npm outdated -g --json`.
- `cargo` — installed version vs latest.
- `custom` — `<tool> --version` compared to an optional expected version.

Rules:

- Installs missing tools always.
- **Updates are scoped to tools this repo manages.** No system-wide
  `apt upgrade`. Anything system-wide or destructive requires confirmation.
- One package failing never aborts the run; failures are collected into the
  final summary and the script exits non-zero if any hard failure occurred.
- Flags: `--dry-run`, `--update` / `--no-update`, `--only <name>`,
  `--skip <name>`, `--yes`.

### Provider engine

`providers/<name>.toml` describes one provider: `name`, `base_url`,
`api_style` (openai / openai-responses / anthropic), `key` (a reference —
`$HOME`-safe helper name, file placeholder, or env var name), `models`
(name, context, output), and the list of `agents` that support it.

`providers/agents.toml` is the **single selection**: it maps each agent to its
default provider. Changing a provider is editing this file (or
`providers set <agent> <name>`); rendering is then run explicitly.

`scripts/providers` (Python 3 stdlib — `json`, `tomllib`, plus a tiny TOML
writer; Python 3 ships with Ubuntu, so this is not a new dependency) reads the
registry and updates each agent's config:

- **Claude Code** — `settings.json` `env` (`ANTHROPIC_BASE_URL`,
  `ANTHROPIC_MODEL`) + `apiKeyHelper`.
- **Codex** — `config.toml` `[model_providers.<n>]`, `model_provider`, and
  `auth.command`.
- **OpenCode** — provider block in `opencode.json` (key via env placeholder).
- **Command Code** — `providers.json` with a helper command.
- **Qwen** — `settings.json` `modelProviders` (env key + base URL).
- **MiMo** — `mimocode.json`.
- **Gemini** — not a Token Harbor client (uses personal OAuth); the registry
  records this and the render step leaves it alone.

Two invariants for the render step:

1. **Never drop unknown keys.** Non-provider settings the user hand-tuned
   (permissions, theme, MCP servers, trusted projects) must survive. Writes are
   atomic (temp file + rename).
2. **Edit the repo copy.** Because live paths are symlinks into the repo,
   rendering writes into the tracked file, so every generated change is
   version-controlled and immediately live.

**Ownership (resolves duplication).** The provider registry is canonical *only
for provider fields*. Agent config files are canonical for everything else.
The existing hand-built Token Harbor artifacts (`key-helper.sh`, `env.sh`,
`claude-settings.json`, `claude-proxy.py`, the isolated Qwen profile) and the
`th-*` wrappers are **preserved and tracked** as the side-by-side profile
mechanism; they coexist with the registry (registry = default wiring, `th-*` =
optional isolated profiles). `configs/tokenharbor/claude-settings.json` is the
profile settings used by `th-claude`; `configs/agents/claude/settings.json` is
the default Claude config. They are different artifacts, both rendered.

Rendering is an **explicit command** (`bootstrap.sh --providers` or
`scripts/providers apply`), not part of every bootstrap run, so re-runs do not
create git churn and the core bootstrap has no hard dependency on a JSON/TOML
tool beyond Python 3.

### Managed-file classification: link vs render

- **link (default)** — pure config that no agent rewrites: `wezterm.lua`,
  Nushell config, shell rc files, `gitconfig`, `starship.toml`, Claude
  `settings.json`, OpenCode `opencode.json`, helper scripts, `th-*` wrappers.
- **render** — files an agent also mutates at runtime and that would dirty the
  repo on every session. Codex `config.toml` is the known case (it appends
  `[projects.*]` trust entries). The live file is generated from the repo
  source with runtime sections preserved, instead of symlinked.

Shell rc files (`.bashrc`, `.zshrc`, `.profile`, `.zshenv`) are **link**.
Third-party installers may append blocks (e.g. the Token Harbor block); those
appends land in the tracked repo file and show up as a git diff — which is the
intended single-source-of-truth behavior, not a failure. Bootstrap backs up the
original before the first link.

The render list is kept minimal and explicit.

### Secrets handling

- `secrets/README.md` lists the key files to create, e.g.
  `~/.config/secrets/{tokenharbor,brave,codecraf,railway-asiasouth}.key`.
- Helper scripts (`key-helper.sh`, `env.sh`, `*-helper.sh`) are **code, not
  secrets**, so they live in the repo and are symlinked.
- Bootstrap ensures `~/.config/secrets/` exists with mode `700`, prints which
  key files are missing, then continues. Agents work once keys are present.
- Interface reserved so an encrypted vault or external secret manager can slot
  in later without restructuring.

### Existing config migration and seeding

- New repo at `~/Desktop/coding/hassan-dot-files`.
- Move `wezterm/*` and `nushell/*` into `configs/wezterm` and
  `configs/nushell`.
- Repoint the existing symlinks (`~/.config/wezterm/wezterm.lua`,
  `~/.config/nushell/{config.nu,env.nu}`, autoload, data) into the new repo.
- **Seed agent configs from the live files.** The ~7 agent configs are copied
  from their current live locations into `configs/agents/*`, and shell rc
  files, `gitconfig`, `starship.toml`, and the `~/.config/tokenharbor/` helpers
  are copied likewise. This preserves the working, hand-tuned setup; it is not
  authored fresh from `providers/`.
- Before committing, normalize seeded files per the portability rule: replace
  literal `/home/<user>` paths with PATH shims or env/file placeholders.
- Archive the old `~/dotfiles` (rename to `~/dotfiles.old-<ts>`); do not delete.

### Bootstrap flow

```text
bootstrap.sh
 1. Detect OS/arch (Ubuntu 26.04); warn and continue or refuse otherwise.
 2. Parse flags (--dry-run, --update/--no-update, --only, --skip, --yes).
 3. Packages: check -> install missing / update stale / skip.
 4. Secrets: ensure ~/.config/secrets (700); print missing key files.
 5. Links: apply manifest/links.tsv (backup non-symlink targets).
 6. Providers: only with --providers; render from providers/ (explicit, no churn).
 7. Summary: installed / updated / skipped / failed; non-zero on hard failure.
```

Idempotent and safe to re-run.

### TUI layer (Phase 2) — `hdf`

A light terminal UI that wraps the same `lib/` engine. One command opens it:
`hdf` (a `~/.local/bin` shim pointing at `bin/hdf` in the repo). No browser and
no desktop app; it works over SSH.

- **Tech:** `whiptail` (already installed on Ubuntu) for menus, checklists,
  yes/no prompts, input boxes, and progress gauges. `fzf` may be used for
  selection where it improves the flow. No new dependency. If `whiptail` is
  missing, `hdf` falls back to instructing the user to run `bootstrap.sh`.
- **Same engine, no duplicate logic:** every screen calls into `lib/pkg.sh`,
  `lib/link.sh`, and `scripts/providers` — exactly what the CLI does.
- **Screens:** Status (tool/link state), Install/Update (checklist of
  missing/outdated tools → confirm → progress + log), Links (apply selected),
  Providers (agent → provider → apply), Secrets (which `.key` files are
  missing; open one in `$EDITOR`, never print the value), Doctor (dry-run
  verification summary).
- **Safety:** destructive or system-wide actions ask for confirmation;
  `--dry-run` is available from the UI; key values are never displayed.
- **Upgrade path:** if the exact `linutil`-style full-screen look is wanted,
  the same screens can be reimplemented with Python `curses` (stdlib) without
  changing the engine or the command.

Implementation order: Phase 1 is the engine + bootstrap + migration; Phase 2 is
this TUI on top of the finished engine.

### Initial managed set (starting point, extensible)

- **Terminal:** WezTerm.
- **Shells:** Nushell (config, env, autoload, data), Bash (`.bashrc`,
  `.profile`), Zsh (`.zshrc`, `.zshenv`), `starship.toml`, `.gitconfig`.
- **Agents:** Claude Code, Codex, Qwen Code, Command Code, OpenCode, MiMo Code,
  Gemini CLI.
- **Packages (proposed):** git, curl, nushell, wezterm, nvim (LazyVim),
  starship, zoxide, eza, bat, fd, ripgrep, node, npm/pnpm, python3, gh,
  wrangler, cf, and the agent CLIs.

### Decisions made here (calls, so they can be checked)

- New repo at `~/Desktop/coding/hassan-dot-files`; absorb existing
  `~/dotfiles` content; **archive, never delete**, the old directory.
- Repo root is derived from the script location; symlinks are **relative**, so
  the repo works from any clone path and across usernames.
- No absolute `$HOME` paths in tracked files: helpers and MCP binaries are
  reached through `~/.local/bin` shims; tools that need a path use env/file
  placeholders.
- Updates are scoped to repo-managed tools; no unasked system-wide upgrade.
- Volatile agent files use **render**; everything else (including shell rc)
  uses **link**, and installer appends into linked rc files become git diffs by
  design.
- Provider registry is canonical only for provider fields; the existing
  `~/.config/tokenharbor/` artifacts and `th-*` wrappers are preserved and
  tracked as side-by-side profiles. Rendering is explicit (`--providers`), in
  Python 3 stdlib.
- Agent and shell configs are **seeded from the current live files** at
  migration time, then normalized for portability.
- Helper scripts stay in the repo (they reference keys, they are not keys).
- The light GUI is a **terminal UI** (`hdf`, whiptail), Phase 2, wrapping the
  same engine; no web GUI and no packaged desktop app.

## What's left to the builder

- The exact initial package list and each package's install/update commands.
- The precise merge/render implementation for provider injection per agent.
- Verification of each agent's real config path and how volatile it is.
- Verification that each tool accepts PATH-name helper commands (Claude
  `apiKeyHelper`, Codex `auth.command`, Command Code `!command`); if one rejects
  a bare name, only that field is rendered instead of linked.
- Fonts, keyboard shortcuts at the OS level, and GNOME settings — out of scope
  unless the user adds them.
