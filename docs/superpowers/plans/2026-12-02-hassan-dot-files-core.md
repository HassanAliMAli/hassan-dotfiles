# hassan-dot-files — Phase 1 (Core Engine) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

> **Status: superseded** by `docs/superpowers/specs/2026-12-17-litellm-proxy-for-claude-design.md` for the Claude proxy; the rest of this document is historical.

**Goal:** Build the core of `hassan-dot-files`: a declarative manifest, a symlink engine, a package engine, a secrets check, a provider renderer, and an idempotent `bootstrap.sh`, with the current machine migrated onto it.

**Architecture:** A POSIX/bash project driven by two TSV manifests (`links.tsv`, `packages.tsv`). `bootstrap.sh` derives the repo root from its own location, then runs packages → secrets → links → (optional) providers. Symlinks are per-file and relative. Provider rendering is a Python 3 stdlib script that edits the tracked config files in place. No secrets are stored.

**Tech Stack:** Bash (POSIX where possible), GNU/uutils coreutils, `python3` 3.14 stdlib (`json`, `tomllib`), `whiptail` only in Phase 2.

**Spec:** `docs/superpowers/specs/2026-12-02-hassan-dot-files-design.md`

## Global Constraints

- Target: Ubuntu 26.04; login shell is Bash; WezTerm launches Nushell.
- No new runtime dependency beyond `git` + POSIX/bash + coreutils + preinstalled `python3`.
- Every managed file reaches its live path through a **per-file relative symlink**; never symlink whole app directories.
- **No absolute `/home/<user>` paths in tracked files.** Use bare PATH names, `$HOME`, or `{env:...}` / `{file:...}` placeholders.
- No key values in the repo; keys live in `~/.config/secrets/*.key` (mode 600).
- `bootstrap.sh` must be idempotent and safe to re-run.
- Updates are scoped to repo-managed tools; never a system-wide `apt upgrade` without explicit confirmation.
- Destructive or system-wide actions require confirmation; `--dry-run` must change nothing.
- Testing policy: this project follows the user's opt-in policy — **no automated test suite** unless the user asks. Each task ends with an explicit verification command and expected output.
- **Phase 2 (TUI `hdf`) is a separate plan** and is not built here.

## Review Focus

- A link target that already exists as a real file or a foreign symlink — must be backed up (or, in dry-run, reported), never silently clobbered.
- Re-running the whole bootstrap on an already-set-up machine — must skip everything, create no duplicate backups, and produce no repo churn.
- A machine with a different `$HOME` or username — relative symlinks and PATH shims must keep every config working.
- A missing tool or a failing check/update command — one failure must not abort the run; the summary must report it and exit non-zero.
- A config file with unknown or hand-tuned keys — provider rendering must preserve them.

---

## File Structure

```text
hassan-dot-files/
├── bootstrap.sh                 # entrypoint: flags, steps, summary
├── lib/
│   ├── log.sh                   # logging + dry-run-aware run()
│   ├── link.sh                  # per-file relative symlinks + backup
│   ├── pkg.sh                   # install / update / skip engine
│   └── secrets.sh               # key-file presence check
├── manifest/
│   ├── links.tsv                # source \t target
│   ├── packages.tsv             # name \t check \t install \t update \t kind \t stale
│   ├── shims.tsv                # name \t target (~-relative binary)
│   └── secrets.tsv              # path \t description
├── configs/                     # seeded configs (migration)
│   ├── wezterm/wezterm.lua
│   ├── nushell/{config.nu, env.nu, autoload/, data/}
│   ├── shells/{bashrc, zshrc, zshenv, profile}
│   ├── git/gitconfig
│   ├── starship/starship.toml
│   ├── tokenharbor/{env.sh, key-helper.sh, claude-settings.json, claude-proxy.py, bin/}
│   └── agents/{claude, codex, opencode, qwen, commandcode, mimo, gemini}/
├── providers/
│   ├── tokenharbor.toml
│   ├── codecraf.toml            # optional; created if a second provider is needed
│   └── agents.toml              # agent -> provider selection
├── scripts/
│   └── providers                # python3 renderer: list | apply | set
├── secrets/README.md
├── .gitignore
├── README.md
└── docs/superpowers/{specs,plans}/
```

---

### Task 1: Scaffold, logging, and dry-run runner

**Files:**
- Create: `bootstrap.sh`, `lib/log.sh`, `.gitignore`
- Test: manual verification below

**Interfaces:**
- Consumes: nothing.
- Produces:
  - `log_info MSG`, `log_ok MSG`, `log_warn MSG`, `log_err MSG`, `die MSG`
  - `run CMD...` — prints `+ CMD`, returns 0 without executing when `DRY_RUN=1`, otherwise executes it and propagates the exit code.
  - Globals set by `bootstrap.sh`: `REPO_ROOT`, `DRY_RUN` (0/1), `ASSUME_YES` (0/1), `NO_BACKUP` (0/1), `UPDATE` (default 1).

- [ ] **Step 1: Write `lib/log.sh`**

Implement the five log functions (colors only when `[ -t 1 ]`) and `run()` exactly as specified above. `die()` logs to stderr and exits 1. No `set -e` inside the library.

- [ ] **Step 2: Write `bootstrap.sh` skeleton**

`#!/usr/bin/env bash` + `set -euo pipefail`. `REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"`, source `lib/*.sh`, parse `--dry-run`, `--yes`, `--no-backup`, `--update`, `--no-update`, `--help`; unknown flag → usage + exit 2. Stub step functions `step_os`, `step_packages`, `step_secrets`, `step_shims`, `step_links`, `step_providers`, `step_summary` that log "not implemented yet" and return 0. `--help` prints usage and exits 0. `chmod +x bootstrap.sh`.

- [ ] **Step 3: Write `.gitignore`**

Ignore `*.bak.*`, `*.swp`, `.DS_Store`, and `secrets/*.key`.

- [ ] **Step 4: Verify**

```bash
cd ~/Desktop/coding/hassan-dot-files
bash -n bootstrap.sh lib/log.sh
./bootstrap.sh --help          # usage, exit 0
./bootstrap.sh --nope; echo $? # usage, exit 2
DRY_RUN=1 bash -c 'source lib/log.sh; run rm -rf /tmp/should-not-exist'; echo $?
# Expected: "+ rm -rf /tmp/should-not-exist" then 0; path still absent
```

- [ ] **Step 5: Commit**

```bash
git init -q && git add -A
git commit -m "chore: scaffold bootstrap, logging, and dry-run runner"
```

---

### Task 2: Symlink engine

**Files:**
- Create: `lib/link.sh`
- Modify: `bootstrap.sh` (implement `step_links`)
- Test: manual verification with a temporary `HOME`

**Interfaces:**
- Consumes: `log_*`, `run`, `DRY_RUN`, `NO_BACKUP`, `REPO_ROOT`.
- Produces:
  - `link_apply SRC_ABS TARGET_ABS`
  - `link_apply_manifest MANIFEST_PATH`
- `links.tsv` columns: `source<TAB>target`; `source` is repo-relative, `target` is home-relative; `#` comments and blank lines skipped; `~` in target expands to `$HOME`.

- [ ] **Step 1: Implement `link_apply`**

Behavior, in order:
1. Resolve `SRC_ABS` (must exist; else `log_err` + return 1).
2. If `TARGET_ABS` is a symlink whose `realpath` equals `SRC_ABS` → `log_ok "ok <target>"`, return 0.
3. If `TARGET_ABS` is a real directory (not symlink) → `log_err "refusing to link over a directory: <target>"`, return 1.
4. If `TARGET_ABS` exists as a real file, or is a symlink (`[ -e ]` or `[ -L ]`): with `NO_BACKUP=0`, `run mv "$TARGET_ABS" "$TARGET_ABS.bak.$(date +%Y%m%d-%H%M%S)"` (a dangling symlink is moved too); with `NO_BACKUP=1`, `run rm -f "$TARGET_ABS"`. Log which happened.
5. `run mkdir -p "$(dirname "$TARGET_ABS")"`.
6. `REL="$(realpath --relative-to="$(dirname "$TARGET_ABS")" "$SRC_ABS")"`; `run ln -sfn -- "$REL" "$TARGET_ABS"`.

- [ ] **Step 2: Implement `link_apply_manifest`**

Read the TSV line by line (`IFS=$'\t' read -r src tgt`), skip `#`/blank, expand `~`, resolve `src` under `REPO_ROOT`, call `link_apply`, count ok/failed, return 1 if any failed.

- [ ] **Step 3: Wire `step_links` in `bootstrap.sh`**

Call `link_apply_manifest "$REPO_ROOT/manifest/links.tsv"` when `--links` is selected (default: yes unless `--packages`/`--providers` only).

- [ ] **Step 4: Verify (temp HOME, no real changes)**

```bash
T="$(mktemp -d)"; export HOME="$T"
mkdir -p "$T/.config/demo"; echo old > "$T/.config/demo/file.conf"
printf 'configs/demo/file.conf\t~/.config/demo/file.conf\n' > /tmp/links.test.tsv
mkdir -p configs/demo && echo new > configs/demo/file.conf
bash -c 'source lib/log.sh; source lib/link.sh; link_apply_manifest /tmp/links.test.tsv'
readlink "$T/.config/demo/file.conf"                 # relative path to repo file
cat "$T/.config/demo/file.conf"                      # "new"
ls "$T/.config/demo" | grep -c 'file.conf.bak.'      # 1
bash -c 'source lib/log.sh; source lib/link.sh; link_apply_manifest /tmp/links.test.tsv'  # skips
rm -rf "$T" configs/demo
```

Expected: first run backs up and links; second run prints `ok` and creates no second backup.

- [ ] **Step 5: Commit**

```bash
git add lib/link.sh bootstrap.sh
git commit -m "feat: add per-file symlink engine with backups"
```

---

### Task 3: Package engine

**Files:**
- Create: `lib/pkg.sh`
- Modify: `bootstrap.sh` (implement `step_packages`)

**Interfaces:**
- Consumes: `log_*`, `run`, `DRY_RUN`, `UPDATE`, `ONLY`, `SKIP`, `ASSUME_YES`.
- Produces:
  - `pkg_installed CHECK_CMD` → 0/1
  - `pkg_stale KIND NAME UPDATED_CMD STALE_CMD` → 0/1
  - `pkg_apply_manifest MANIFEST_PATH` → sets counters `PKG_INSTALLED`, `PKG_UPDATED`, `PKG_SKIPPED`, `PKG_FAILED`
- `packages.tsv` columns: `name<TAB>check<TAB>install<TAB>update<TAB>kind<TAB>stale`; use `-` for empty fields. `kind` ∈ `apt | npm-global | custom`.

- [ ] **Step 1: Implement `pkg_installed`**

Run `CHECK_CMD` via `bash -c` with a 60s timeout; return its exit code.

- [ ] **Step 2: Implement `pkg_stale`**

- `apt`: `apt-get -s install "$NAME" 2>/dev/null | grep -q '^Inst '`.
- `npm-global`: compare `npm view "$NAME" version` with `npm ls -g --depth=0 "$NAME"` parsed version; stale when they differ.
- `custom`: run `STALE_CMD` if it is not `-`; otherwise return 1 (never auto-update).

- [ ] **Step 3: Implement `pkg_apply_manifest`**

For each row, honoring `ONLY`/`SKIP` (comma lists) and an interactive confirm when `ASSUME_YES=0`:
1. If not installed → `run INSTALL_CMD`; failure → `PKG_FAILED+=1`, `log_err`, continue.
2. Else if `UPDATE=1` and `pkg_stale` → `run UPDATE_CMD`; failure → `PKG_FAILED+=1`, continue.
3. Else → `PKG_SKIPPED+=1`.
Return 1 if `PKG_FAILED > 0`.

- [ ] **Step 4: Wire `step_packages`**

Call `pkg_apply_manifest "$REPO_ROOT/manifest/packages.tsv"`.

- [ ] **Step 5: Verify**

```bash
cat > /tmp/pkgs.test.tsv <<'EOF'
definitely-not-a-real-pkg	command -v definitely-not-a-real-pkg	echo installing	echo updating	custom	-
EOF
DRY_RUN=1 bash -c 'source lib/log.sh; source lib/pkg.sh; pkg_apply_manifest /tmp/pkgs.test.tsv; echo "installed=$PKG_INSTALLED skipped=$PKG_SKIPPED failed=$PKG_FAILED"'
# Expected: "+ echo installing", installed=1 skipped=0 failed=0 (nothing actually run)
```

- [ ] **Step 6: Commit**

```bash
git add lib/pkg.sh bootstrap.sh
git commit -m "feat: add package install/update/skip engine"
```

---

### Task 4: Manifests for links, packages, shims, secrets

**Files:**
- Create: `manifest/links.tsv`, `manifest/packages.tsv`, `manifest/shims.tsv`, `manifest/secrets.tsv`

**Interfaces:**
- Consumes: the formats defined in Tasks 2, 3, 6, 7.
- Produces: the declarative mapping the whole bootstrap reads.

- [ ] **Step 1: Write `manifest/links.tsv`**

One row per managed file (exact live paths from the spec's Managed Set), e.g.:

```text
configs/wezterm/wezterm.lua	~/.config/wezterm/wezterm.lua
configs/nushell/config.nu	~/.config/nushell/config.nu
configs/nushell/env.nu	~/.config/nushell/env.nu
configs/nushell/autoload/commands.nu	~/.config/nushell/autoload/commands.nu
configs/nushell/autoload/prompt-right.nu	~/.config/nushell/autoload/prompt-right.nu
configs/nushell/data/lazyvim-keymaps.json	~/.config/nushell/data/lazyvim-keymaps.json
configs/shells/bashrc	~/.bashrc
configs/shells/zshrc	~/.zshrc
configs/shells/zshenv	~/.zshenv
configs/shells/profile	~/.profile
configs/git/gitconfig	~/.gitconfig
configs/starship/starship.toml	~/.config/starship.toml
configs/tokenharbor/env.sh	~/.config/tokenharbor/env.sh
configs/tokenharbor/key-helper.sh	~/.config/tokenharbor/key-helper.sh
configs/tokenharbor/claude-settings.json	~/.config/tokenharbor/claude-settings.json
configs/tokenharbor/claude-proxy.py	~/.config/tokenharbor/claude-proxy.py
configs/tokenharbor/bin/th-claude	~/.local/bin/th-claude
# ... one row per th-* wrapper
configs/agents/claude/settings.json	~/.claude/settings.json
configs/agents/opencode/opencode.json	~/.config/opencode/opencode.json
configs/agents/qwen/settings.json	~/.qwen/settings.json
configs/agents/commandcode/config.json	~/.commandcode/config.json
configs/agents/commandcode/providers.json	~/.commandcode/providers.json
configs/agents/mimo/mimocode.json	~/.config/mimocode/mimocode.json
configs/agents/gemini/settings.json	~/.gemini/settings.json
# codex config.toml is RENDER, not link — do not add it here
```

- [ ] **Step 2: Write `manifest/packages.tsv`**

Include the proposed tools with real commands, e.g.:

```text
git	command -v git	-	-	apt	-
curl	command -v curl	-	-	apt	-
nushell	command -v nu	sudo apt-get install -y nushell	-	apt	-
wezterm	command -v wezterm	-	-	custom	-
ripgrep	command -v rg	sudo apt-get install -y ripgrep	-	apt	-
fd-find	command -v fdfind	sudo apt-get install -y fd-find	-	apt	-
bat	command -v batcat	sudo apt-get install -y bat	-	apt	-
eza	command -v eza	sudo apt-get install -y eza	-	apt	-
starship	command -v starship	sudo apt-get install -y starship	-	apt	-
zoxide	command -v zoxide	sudo apt-get install -y zoxide	-	apt	-
node	command -v node	-	-	custom	-
python3	command -v python3	-	-	apt	-
gh	command -v gh	sudo apt-get install -y gh	-	apt	-
pnpm	command -v pnpm	npm install -g pnpm@latest	npm install -g pnpm@latest	npm-global	-
wrangler	command -v wrangler	npm install -g wrangler@latest	npm install -g wrangler@latest	npm-global	-
claude	command -v claude	npm install -g @anthropic-ai/claude-code@latest	npm install -g @anthropic-ai/claude-code@latest	npm-global	-
gemini	command -v gemini	npm install -g @google/gemini-cli@latest	npm install -g @google/gemini-cli@latest	npm-global	-
codex	command -v codex	npm install -g @openai/codex@latest	npm install -g @openai/codex@latest	npm-global	-
```

(Exact package/CLI names are checked against the machine during implementation; any that differ are corrected in this task.)

- [ ] **Step 3: Write `manifest/shims.tsv` and `manifest/secrets.tsv`**

`shims.tsv`: `name<TAB>~-relative-target`, e.g. `tokenharbor-key-helper	~/.config/tokenharbor/key-helper.sh`, `context7-mcp	~/.local/share/apex-ai/npm/node_modules/.bin/context7-mcp`, `playwright-mcp	~/.local/share/apex-ai/npm/node_modules/.bin/playwright-mcp`, `serena	~/.local/share/apex-ai/bin/serena`, `chrome-devtools-mcp	~/.local/share/apex-ai/npm/node_modules/.bin/chrome-devtools-mcp`. Do not add `github-mcp-server`; it is already a real binary on PATH.

`secrets.tsv`: `path<TAB>description`, e.g. `~/.config/secrets/tokenharbor.key<TAB>Token Harbor API key`, `~/.config/secrets/brave.key<TAB>Brave Search API key`, `~/.config/secrets/codecraf.key<TAB>CodeCraft API key`, `~/.config/secrets/railway-asiasouth.key<TAB>Railway Asia South key`.

- [ ] **Step 4: Verify**

```bash
awk -F'\t' 'NF!=2 && $0 !~ /^#/ && NF>0 {print "bad row:", NR}' manifest/links.tsv
awk -F'\t' 'NF!=6 && $0 !~ /^#/ && NF>0 {print "bad row:", NR}' manifest/packages.tsv
DRY_RUN=1 ./bootstrap.sh --links
DRY_RUN=1 ./bootstrap.sh --packages
```

Expected: no "bad row" lines; dry-run prints the planned actions and exits 0.

- [ ] **Step 5: Commit**

```bash
git add manifest
git commit -m "feat: add links, packages, shims, and secrets manifests"
```

---

### Task 5: Migration and seeding

**Files:**
- Create: `configs/**` (seeded copies)
- Modify: nothing live yet

**Interfaces:**
- Consumes: `REPO_ROOT`, `run`.
- Produces: `configs/` populated so Tasks 2 and 8 can link/render it.

- [ ] **Step 1: Absorb `~/dotfiles`**

Copy (not move yet) `~/dotfiles/wezterm/wezterm.lua` → `configs/wezterm/wezterm.lua` and `~/dotfiles/nushell/{config.nu,env.nu,autoload/*,data/*}` → `configs/nushell/…`.

- [ ] **Step 2: Seed the live configs**

Copy the current live files into `configs/` exactly as listed in `manifest/links.tsv` (shell rc, gitconfig, starship, tokenharbor helpers + `th-*`, and every agent config except Codex `config.toml`, which is seeded separately in Task 9 as the render source). Use `cp -a`.

- [ ] **Step 3: Remove secrets and absolute paths from seeded files**

- Delete any seeded file that contains a literal key value (verify with a grep for `sk-`, `thk_`, `AIza`, 40+ char tokens); none should remain.
- Replace literal `/home/hassanalimali` occurrences: in shell scripts with `$HOME`; in JSON/TOML with the placeholder or bare-name form defined in Task 7. Record every replacement in the commit message.

- [ ] **Step 4: Verify**

```bash
grep -RIn --exclude-dir=.git -E '/home/hassanalimali|sk-[A-Za-z0-9]{16,}|thk_|AIza' configs/ && echo "FIX NEEDED" || echo "clean"
```

Expected: `clean`.

- [ ] **Step 5: Commit**

```bash
git add configs
git commit -m "feat: seed managed configs from the live machine"
```

---

### Task 6: Shims and live cut-over

**Files:**
- Modify: `bootstrap.sh` (add `step_shims`, call it before `step_links`)
- Modify: `manifest/links.tsv` (already written)

**Interfaces:**
- Consumes: `manifest/shims.tsv`, `manifest/links.tsv`, `link_apply`.
- Produces: `~/.local/bin` shims and live symlinks pointing into the repo.

- [ ] **Step 1: Implement `step_shims`**

For each `shims.tsv` row: expand `~`, skip with `log_warn` if the target does not exist, else create `~/.local/bin/<name>` as a symlink to the target (mkdir `~/.local/bin` first). Idempotent.

- [ ] **Step 2: Repoint existing symlinks and apply the manifest**

Run `./bootstrap.sh --links --no-backup` for targets already symlinked to `~/dotfiles/…` (they are replaced, not backed up), then a normal `./bootstrap.sh --links` for the rest. Confirm each target now resolves inside `hassan-dot-files`.

- [ ] **Step 3: Archive the old dotfiles**

`mv ~/dotfiles ~/dotfiles.old.$(date +%Y%m%d-%H%M%S)`.

- [ ] **Step 4: Verify**

```bash
readlink -f ~/.config/wezterm/wezterm.lua    # .../hassan-dot-files/configs/wezterm/wezterm.lua
readlink -f ~/.bashrc                        # .../hassan-dot-files/configs/shells/bashrc
command -v tokenharbor-key-helper            # ~/.local/bin/tokenharbor-key-helper
tokenharbor-key-helper >/dev/null; echo $?   # 0 (key file exists)
wezterm --version >/dev/null && nu -c 'print ok'
```

Expected: all resolve into the repo; helper and tools still work.

- [ ] **Step 5: Commit**

```bash
git add bootstrap.sh
git commit -m "feat: add shims step and cut live configs over to the repo"
```

---

### Task 7: Secrets check

**Files:**
- Create: `lib/secrets.sh`, `secrets/README.md`
- Modify: `bootstrap.sh` (implement `step_secrets`)

**Interfaces:**
- Consumes: `manifest/secrets.tsv`, `log_*`, `run`.
- Produces: `check_secrets MANIFEST` → ensures `~/.config/secrets` is mode 700, warns for each missing key file, never prints values; returns 0 (missing keys are not fatal).

- [ ] **Step 1: Write `lib/secrets.sh`**

`check_secrets`: `run mkdir -p -m 700 "$HOME/.config/secrets"`; `run chmod 700 "$HOME/.config/secrets"`; for each row, expand `~`, if not readable → `log_warn "missing key: <path> (<description>)"`; print a closing hint pointing to `secrets/README.md`.

- [ ] **Step 2: Write `secrets/README.md`**

List each key file, how to create it (`install -m 600 /dev/null <file>` then edit), the env var / helper that references it, and a warning never to commit keys.

- [ ] **Step 3: Wire `step_secrets`**

Call `check_secrets "$REPO_ROOT/manifest/secrets.tsv"`.

- [ ] **Step 4: Verify**

```bash
T="$(mktemp -d)"; HOME="$T" bash -c 'source lib/log.sh; source lib/secrets.sh; check_secrets manifest/secrets.tsv'
stat -c '%a' "$T/.config/secrets"      # 700
rm -rf "$T"
```

Expected: warning per missing key, `700`, exit 0.

- [ ] **Step 5: Commit**

```bash
git add lib/secrets.sh secrets bootstrap.sh
git commit -m "feat: add non-fatal secrets presence check"
```

---

### Task 8: Provider registry and renderer

**Files:**
- Create: `providers/tokenharbor.toml`, `providers/agents.toml`, `scripts/providers`
- Modify: `configs/agents/*` (only provider fields)

**Interfaces:**
- Consumes: `providers/*.toml`, `providers/agents.toml`, `configs/agents/**`.
- Produces: `scripts/providers` CLI: `list`, `set <agent> <provider>`, `apply`; exit 0 on success.
- Provider schema (`providers/<name>.toml`):
  ```toml
  name = "Token Harbor"
  api_style = "openai"                 # openai | openai-responses | anthropic
  base_url = "https://tokenharbor.ai/v1"
  anthropic_base_url = "https://tokenharbor.ai"
  key_helper = "tokenharbor-key-helper" # bare PATH name
  env_key = "TOKENHARBOR_API_KEY"
  [[models]]
  id = "deepseek-v4.1-flash:free"
  name = "DeepSeek V4.1 Flash (Free)"
  context = 1048576
  output = 32000
  ```
- Selection (`providers/agents.toml`): `[agents]` table mapping `claude|codex|opencode|qwen|commandcode|mimo|gemini` to a provider name or `"none"`.

- [ ] **Step 1: Write the registry and selection files**

`providers/tokenharbor.toml` from the machine's current Token Harbor values. `providers/agents.toml` with all seven agents → `tokenharbor`, except `gemini = "none"`.

- [ ] **Step 2: Implement `scripts/providers` (python3)**

- Load all `providers/*.toml` with `tomllib`, load `agents.toml`, load `configs/agents/**`.
- `list`: print `agent -> provider (base_url)`.
- `set AGENT PROVIDER`: rewrite the `[agents]` entry in `agents.toml` (atomic write).
- `apply`: for each agent in the selection with a provider, update only provider fields:
  - **claude** (`settings.json`): `apiKeyHelper = key_helper`; `env.ANTHROPIC_BASE_URL = anthropic_base_url`; `env.ANTHROPIC_MODEL` and the three `ANTHROPIC_DEFAULT_*_MODEL` = first model id.
  - **codex** (`config.toml`): regenerate only the region between `# >>> providers-managed >>>` and `# <<< providers-managed <<<` with `model_provider`, `[model_providers.<name>]` (`base_url`, `wire_api` = `"responses"` for `openai-responses`, `"chat"` for `openai`), and `[model_providers.<name>.auth] command = [key_helper]`. Everything outside the markers is preserved verbatim (read + line scan, no TOML serialization).
  - **opencode** (`opencode.json`): merge `providers.<name> = {name, env:[env_key], settings:{baseURL: base_url}}` and `models` into the existing JSON; preserve all other keys.
  - **qwen** (`settings.json`): `modelProviders.openai` = models with `id`, `name`, `envKey = env_key`, `baseUrl`; `model.name` = first id.
  - **commandcode** (`providers.json`): `provider.<name> = {name, baseURL, apiKey: "!" + key_helper, models}`.
  - **mimo** (`mimocode.json`): provider block with `baseURL`, `apiKey` via env/file placeholder, models.
  - **gemini**: if selection is `none`, skip.
- All writes: build the new content in memory, write to `<file>.tmp` in the same dir, `os.replace` (atomic), `json.dumps(indent=2)` for JSON. Never drop unknown keys. `chmod +x scripts/providers`.

- [ ] **Step 3: Wire `step_providers`**

`step_providers` runs `python3 "$REPO_ROOT/scripts/providers" apply`; only called when `--providers`.

- [ ] **Step 4: Mark the codex managed region**

In `configs/agents/codex/config.toml`, wrap the existing provider lines in the two markers above before the first `apply`.

- [ ] **Step 5: Verify**

```bash
python3 scripts/providers list                    # all agents -> tokenharbor
cp configs/agents/claude/settings.json /tmp/s.json
python3 scripts/providers apply
python3 scripts/providers apply                   # second run: no change
diff <(cat /tmp/s.json) configs/agents/claude/settings.json | head   # only provider fields differ
python3 - <<'PY'
import json; d=json.load(open("configs/agents/opencode/opencode.json"))
assert "mcp" in d and "plugins" in d, "unknown keys were dropped"
print("preserved")
PY
```

Expected: `preserved`; second `apply` is a no-op; unknown keys survive.

- [ ] **Step 6: Commit**

```bash
git add providers scripts configs/agents
git commit -m "feat: add provider registry and renderer"
```

---

### Task 9: Bootstrap orchestration, summary, README

**Files:**
- Modify: `bootstrap.sh` (real steps + summary + flags `--packages`, `--links`, `--providers`, `--all`)
- Create: `README.md`

**Interfaces:**
- Consumes: every prior task.
- Produces: the single entrypoint described in the spec.

- [ ] **Step 1: Wire the steps**

Order: `step_os` (warn unless Ubuntu 26.04), `step_packages`, `step_secrets`, `step_shims`, `step_links`, then `step_providers` only with `--providers`, then `step_summary`. Support `--packages`/`--links`/`--providers` to run a subset, and `--all` (default) for everything except providers.

- [ ] **Step 2: Implement `step_summary`**

Print counts for packages (`installed/updated/skipped/failed`), links (`ok/failed`), missing keys, and provider selection. Exit 1 if any hard failure, else 0.

- [ ] **Step 3: Write `README.md`**

Document: what the repo is, `git clone` + `./bootstrap.sh`, flags, how keys are provided (link to `secrets/README.md`), how to add a provider (`providers/<name>.toml` + `providers/agents.toml` + `scripts/providers apply`), the link/render distinction, and how to roll back (backups + `git`).

- [ ] **Step 4: Verify (dry-run only, against the real machine)**

```bash
./bootstrap.sh --dry-run
./bootstrap.sh --dry-run --no-update
```

Expected: prints a complete plan, changes nothing (`git status` clean), exits 0.

- [ ] **Step 5: Commit**

```bash
git add bootstrap.sh README.md
git commit -m "feat: orchestrate bootstrap steps and document usage"
```

---

## Self-Review Notes

- **Spec coverage:** G1–G6 are covered by Tasks 1–9; G7 (TUI) is explicitly deferred to Phase 2.
- **Interfaces:** `link_apply`/`link_apply_manifest`, `pkg_*`, `check_secrets`, `scripts/providers` names and signatures are consistent across tasks.
- **Review Focus tests:** target-clobber (Task 2), re-run/idempotence (Tasks 2, 3, 6, 8), portability (Task 5), failing package (Task 3), unknown keys (Task 8).
- **Open builder checks:** confirm each tool accepts bare PATH names for `apiKeyHelper` / `auth.command` / `!command` (Task 8); if not, render only that field.