# Provider lifecycle and one-command activation — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every agent starts at its official default; every configured provider is one command away; adding a provider is one validated wizard.

**Architecture:** `providers/catalog.toml` remains the only registry. A shared Python module validates it and renders canonical TOML, command-link rows, and the env map. `scripts/providers` gains `sync`, `attach`, `add`, and `test`; `provider-switch` and `official-agents` consume the same module; `hdf` reads the catalog instead of hardcoded lists.

**Tech Stack:** Python 3.14 stdlib (`tomllib`, `urllib`, `argparse`), Bash 5, POSIX shell, Nushell, whiptail. No new dependencies.

**Spec:** `docs/superpowers/specs/2026-12-05-provider-lifecycle-design.md`

## Global Constraints

- Work on branch `feat/hcnsec-proxy-autostart` (PR #1). Never commit directly to `main`.
- Never modify `configs/agents/opencode/opencode.json` or `~/.config/opencode/opencode.json` unless the task explicitly says so. OpenCode is excluded from `default-all` and from default `attach`.
- Never print, log, or commit a key value. Reading a key into memory for validation is allowed; output reports only paths, lengths, or HTTP status.
- Provider id: `^[a-z][a-z0-9-]{0,31}$`, not in `{default, official, openai, provider-switch, hdf, none}`.
- Key file: basename matching `^[A-Za-z0-9][A-Za-z0-9._-]*$`; real path is always `~/.config/secrets/<key_file>`.
- `env_key`: `^[A-Z][A-Z0-9_]*$`; unique across the catalog.
- URLs must start with `http://` or `https://`. `context` is an integer `1024..10000000`.
- Codex always uses `wire_api = "responses"`.
- All writes are atomic (`tempfile` + `os.replace`), preserve the target mode, and make a timestamped backup first.
- Python 3.11+ stdlib only. Bash 5. No new packages.
- No test suite is added: this repo has none and `AGENTS.md` makes testing opt-in. Each task verifies through sandboxed `HOME`/repo copies and idempotency checks.
- Keep legacy commands working: `provider-switch PROVIDER AGENT`, `official-agent NAME`, `official-all`, `official-agents NAME`, `add-all`, one-off wrappers.

## Review Focus

1. Missing or empty key during activation/attach → clear error naming the path, and **no** config write.
2. Foreign or stale symlink in `~/.local/bin` → only links resolving into this repo's two switchers may be pruned.
3. Provider id containing hyphens (`my-gateway`) → `<provider>-<agent>` must split on the agent suffix, not the last hyphen.
4. `default-all` and default `attach` → OpenCode config byte-identical before/after.
5. Re-running `sync`, `default-*`, or `attach` → idempotent: no duplicate blocks/rows/entries and no spurious backups; malformed catalog fails before any write.

---

## File Structure

| Path | Responsibility |
|---|---|
| `lib/provider_catalog.py` (new) | Load/validate catalog; atomic writes; canonical TOML; link rows; env map; agent metadata. |
| `configs/provider-switch/bin/provider-switch` | Per-agent activation and definition; uses the library. |
| `configs/provider-switch/bin/official-agents` | `default-<agent>` / `default-all` dispatch and reset logic. |
| `scripts/providers` | CLI: `list`, `set`, `apply`, `sync`, `attach`, `add`, `test`; `add-all` alias. |
| `configs/shells/providers-env.sh` (new) | POSIX loader for the generated env map. |
| `configs/shells/{bashrc,zshrc,zshenv,profile}` | Source the loader instead of hand-written key exports. |
| `configs/nushell/env.nu` | Parse the same map with `load-env`. |
| `bin/hdf` | Catalog-driven provider menu plus add/sync/default actions. |
| `configs/agents/codex/config.toml` | Tracked source becomes official default (no active provider). |
| `manifest/links.tsv` | Generated provider-command block. |
| `README.md` | Document new commands and the OpenCode exception. |

---

### Task 1: Shared catalog module

**Files:**
- Create: `lib/provider_catalog.py`
- Commit: `docs/superpowers/specs/2026-12-05-provider-lifecycle-design.md`

**Interfaces:**
- Produces:
  - `class ProviderError(ValueError)`
  - `OFFICIAL_AGENTS = ("claude","codex","opencode","qwen","commandcode","mimo","gemini")`
  - `PROVIDER_AGENTS = ("claude","codex","opencode","qwen","commandcode","mimo")`
  - `AGENT_PATHS: dict[str, str]`
  - `load_catalog(path: Path | None = None) -> dict[str, dict]`
  - `validate_provider(provider_id: str, spec: dict) -> dict`
  - `key_path(spec: dict) -> Path`
  - `agent_path(agent: str) -> Path`
  - `atomic_write(path: Path, text: str, *, mode: int | None = None, backup: bool = True) -> Path | None`
  - `render_catalog(providers: dict[str, dict]) -> str`
  - `link_rows(providers: dict[str, dict]) -> list[tuple[str, str]]`
  - `desired_commands(providers: dict[str, dict]) -> set[str]`
  - `env_map_text(providers: dict[str, dict]) -> str`

- [ ] **Step 1: Commit the approved design doc**

```bash
git add docs/superpowers/specs/2026-12-05-provider-lifecycle-design.md
git commit -m "docs: add provider lifecycle design"
```

- [ ] **Step 2: Implement the module**

Rules: `validate_provider` returns a normalized copy and raises `ProviderError` on bad id/name/URL/key file/env key/model/context or an unknown key (so catalog typos fail loudly). `load_catalog` validates every entry and rejects duplicate `env_key`. `AGENT_PATHS` maps: `claude=.claude/settings.json`, `codex=.codex/config.toml`, `opencode=.config/opencode/opencode.json`, `qwen=.qwen/settings.json`, `commandcode=.commandcode/config.json`, `mimo=.config/mimocode/mimocode.json`, `gemini=.gemini/settings.json`. `link_rows` emits, in catalog order and `PROVIDER_AGENTS` order, `("configs/provider-switch/bin/provider-switch", "~/.local/bin/{id}-{agent}")`, then for `OFFICIAL_AGENTS` plus `all`, `("configs/provider-switch/bin/official-agents", "~/.local/bin/default-{agent}")`. `env_map_text` emits `{env_key}\t{key_path(spec)}\n`. `render_catalog` writes the two-line header from the current file, then one block per provider with only present optional keys, a blank line between blocks, and a trailing newline.

- [ ] **Step 3: Verify on the real catalog**

```bash
python3 -c 'import sys; sys.path.insert(0,"lib"); import provider_catalog as p; c=p.load_catalog(); print(list(c)); print(len(c))'
```
Expected: the five ids in file order, then `5`.

- [ ] **Step 4: Verify rejection and round-trip in a temp directory**

```bash
tmp=$(mktemp -d); cat >"$tmp/bad.toml" <<'EOF'
[providers.Bad_ID]
name = "x"
openai_base_url = "ftp://x"
key_file = "../x.key"
env_key = "x"
model = "m"
context = 1
EOF
python3 -c 'import sys; sys.path.insert(0,"lib"); import provider_catalog as p; p.load_catalog(__import__("pathlib").Path(sys.argv[1]))' "$tmp/bad.toml"; echo "exit=$?"
```
Expected: `ProviderError` naming the first invalid field, exit 1.
Then: `python3 -c 'import sys,tomllib; sys.path.insert(0,"lib"); import provider_catalog as p; c=p.load_catalog(); a=p.render_catalog(c); print(tomllib.loads(a)["providers"]==c, a==p.render_catalog(tomllib.loads(a)["providers"]))'` → `True True`.

- [ ] **Step 5: Commit**

```bash
git add lib/provider_catalog.py
git commit -m "feat(providers): add shared catalog module"
```

### Task 2: `default-<agent>` dispatch in `official-agents`

**Files:**
- Modify: `configs/provider-switch/bin/official-agents`

**Interfaces:**
- Consumes: `load_catalog`, `OFFICIAL_AGENTS`.
- Produces: executable dispatch for `default-<agent>`, `default-all [--include-opencode]`, and unchanged `official-agent NAME`, `official-agents NAME`, `official-all`.

- [ ] **Step 1: Add library import and catalog-driven third-party ids**

Insert the repo `lib/` directory into `sys.path` using `Path(__file__).resolve().parents[3]`. Replace the hardcoded `THIRD_PARTY` tuple with `tuple(load_catalog()) + ("hdf_", "hdf-")`. Keep the existing `CLAUDE_KEYS`.

- [ ] **Step 2: Replace dispatch**

```python
cmd = Path(sys.argv[0]).name
include_opencode = "--include-opencode" in sys.argv[1:]
if cmd == "official-all":
    agents = OFFICIAL_AGENTS                      # legacy: includes OpenCode
elif cmd == "default-all":
    agents = OFFICIAL_AGENTS if include_opencode else tuple(a for a in OFFICIAL_AGENTS if a != "opencode")
elif cmd.startswith("default-") and cmd[8:] in OFFICIAL_AGENTS:
    agents = (cmd[8:],)
elif cmd in ("official-agent", "official-agents") and len(sys.argv) == 2 and sys.argv[1] in OFFICIAL_AGENTS:
    agents = (sys.argv[1],)
else:
    raise ValueError("Use default-AGENT, default-all [--include-opencode], official-agent AGENT, or official-all")
```
`default-gemini` remains a safe no-op (Gemini has no selectors in `transform`).

- [ ] **Step 3: Verify in a sandboxed HOME**

Build a temp repo copy (so `parents[3]` resolves there) and temp HOME with copies of the five live JSON files. Create only `~/.local/bin/default-codex` as a symlink to the copy's `official-agents`, then run it with `HOME` pointing at the sandbox. Seed a Codex `config.toml` with root `model_provider = "tokenrouter"` and an `hdf_tokenrouter` block; seed OpenCode with `"model": "tokenrouter/x"` and hash it before/after.
Expected: `default-codex` removes the root keys and leaves the provider block; `default-all` also resets qwen/mimo/commandcode/claude but leaves the OpenCode hash identical; `default-opencode` changes it; `official-all` still works.

- [ ] **Step 4: Commit**

```bash
git add configs/provider-switch/bin/official-agents
git commit -m "feat(providers): add default-agent commands"
```

---

### Task 3: `providers sync` and `providers list --tsv`

**Files:**
- Modify: `scripts/providers`
- Modify: `manifest/links.tsv`

**Interfaces:**
- Consumes: `load_catalog`, `link_rows`, `desired_commands`, `env_map_text`, `atomic_write`.
- Produces:
  - `scripts/providers list [--tsv]`
  - `scripts/providers sync [--dry-run] [--apply]`
  - `~/.config/hdf/providers.map` (mode 600)

- [ ] **Step 1: Add `list --tsv` and decouple catalog-only subcommands**

Columns: `id name anthropic_base_url openai_base_url key_file env_key model claude_model context`, tab-separated, one provider per line, catalog order. Missing optional values become empty fields.

Also restructure `load()`: `sync`, `test`, and `add` must call `load_catalog()` directly so a stale `providers/agents.toml` selection cannot block them. Keep `list`, `set`, and `apply` reading the selections as today.

- [ ] **Step 2: Implement `sync`**

Owned block markers:
```text
# >>> generated provider commands (scripts/providers sync) >>>
# <<< generated provider commands (scripts/providers sync) <<<
```
Algorithm:
1. Load and validate the catalog (nothing is written on error).
2. Remove the old marker block and any non-block row whose target is in the desired set or matches `~/.local/bin/<id>-<agent>` / `~/.local/bin/default-*` for a known id/agent.
3. Append the freshly generated block: `link_rows()` in order, `source<TAB>target`.
4. Write `manifest/links.tsv` with `atomic_write(..., backup=True)` only if the text changed.
5. Write `env_map_text()` to `~/.config/hdf/providers.map` with `mode=0o600` only if changed.
6. Prune `~/.local/bin`: for each symlink whose real path equals this repo's `configs/provider-switch/bin/provider-switch` or `official-agents`, remove it if its basename is not in `desired_commands() | {"provider-switch","official-agent","official-all","openai-codex"}`. Never touch links resolving elsewhere.
7. If `--apply`, run `bash bootstrap.sh --links`. `--dry-run` performs steps 1–3 in memory and prints the planned additions/prunes without writing. Without either flag, write the manifest and map but do not create symlinks.

- [ ] **Step 3: Verify generation, idempotency, and safe pruning**

In a temp repo copy with temp HOME:
- Run `sync --dry-run`, then `sync --apply`; run `sync --apply` again.
- Compare `sha256sum manifest/links.tsv` and `~/.config/hdf/providers.map` between runs → identical; count backup files → no new backup on the second run.
- Add a temp catalog provider `my-gateway`; run sync; expect `my-gateway-claude` and `my-gateway-codex` rows.
- Create `~/.local/bin/foreign-tool` → `/bin/true` and a stale `~/.local/bin/oldprov-codex` → repo switcher; run sync; expect foreign untouched, stale removed.
- `scripts/providers list --tsv` prints one row per catalog provider with nine tab-separated fields; the first field is the id in catalog order.

- [ ] **Step 4: Commit**

```bash
git add scripts/providers manifest/links.tsv
git commit -m "feat(providers): generate provider commands from the catalog"
```

### Task 4: Load provider keys from the generated map

**Files:**
- Create: `configs/shells/providers-env.sh`
- Modify: `configs/shells/bashrc`, `configs/shells/zshrc`, `configs/shells/zshenv`, `configs/shells/profile`
- Modify: `configs/nushell/env.nu`
- Modify: `manifest/links.tsv`

**Interfaces:**
- Consumes: `~/.config/hdf/providers.map` lines `ENV_KEY<TAB>absolute-key-path`.
- Produces: exported `ENV_KEY` variables in POSIX shells and Nushell; the loader is linked at `~/.config/hdf/providers-env.sh`.

- [ ] **Step 1: Write the POSIX loader**

`configs/shells/providers-env.sh` (no shebang, safe to source under bash/zsh/sh):
- If the map is missing, return 0 silently.
- Read it line by line; skip blanks and `#`.
- Split on one tab; validate `ENV_KEY` matches `^[A-Z][A-Z0-9_]*$` and the path is absolute.
- If the key file is readable and non-empty, read it with `tr -d '\r\n'`, export it, and `unset` the temporary variable.
- Never echo the value. Do not overwrite an already-set variable (same guard as the old Token Harbor block).

- [ ] **Step 2: Source it from all shells**

Replace the hand-written `CODECRAFT_API_KEY` and `tokenharbor env.sh` blocks in `bashrc`, `zshrc`, `zshenv`, and `profile` with:
```sh
if [ -r "$HOME/.config/hdf/providers-env.sh" ]; then
  . "$HOME/.config/hdf/providers-env.sh"
fi
```
Keep `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` and `CLAUDE_CODE_ATTRIBUTION_HEADER` exports. Add the link row to `manifest/links.tsv`:
```text
configs/shells/providers-env.sh	~/.config/hdf/providers-env.sh
```

- [ ] **Step 3: Update Nushell**

Replace the hardcoded CodeCraft/Token Harbor blocks in `configs/nushell/env.nu` with a parse of `~/.config/hdf/providers.map`: read lines, split on tab, and build a record passed to `load-env`, skipping missing/empty key files. Keep `TOKENHARBOR_MODEL` only if still referenced elsewhere; otherwise remove it.

- [ ] **Step 4: Verify without printing secrets**

In a temp HOME, write a map with `DEMO_API_KEY<TAB>/tmp/.../demo.key`, put `abc123` in the key file, then run:
```bash
HOME="$tmp" bash --noprofile --rcfile configs/shells/providers-env.sh -c 'printf %s "$DEMO_API_KEY" | sha256sum'
```
Expected: the same hash as `printf %s abc123 | sha256sum`. Repeat with the map deleted → empty output and exit 0. Repeat in zsh (`zsh -f -c 'source ...; ...'`) and Nushell (assert the value's `str length` equals 6).

- [ ] **Step 5: Commit**

```bash
git add configs/shells configs/nushell/env.nu manifest/links.tsv
git commit -m "feat(shells): load provider keys from the generated map"
```

---

### Task 5: Finish `provider-switch` definitions and hyphen-safe dispatch

**Files:**
- Modify: `configs/provider-switch/bin/provider-switch`

**Interfaces:**
- Consumes: `load_catalog`, `PROVIDER_AGENTS`, `ProviderError`.
- Produces: `provider-switch --add PROVIDER AGENT` works for `codex`, `qwen`, `mimo`, `opencode`, `commandcode`; activation works for all six; `<provider>-<agent>` accepts hyphenated provider ids.

- [ ] **Step 1: Hyphen-safe dispatch**

Replace `command.rsplit("-", 1)` with: for each agent in `PROVIDER_AGENTS` (longest names first if needed), if `command.endswith("-" + agent)`, set `provider = command[:-(len(agent)+1)]`, `agent = agent`. Reject an empty provider or the bare `provider-switch` name.

- [ ] **Step 2: Fail clearly for unsupported transport**

At the top of activation, if `agent == "claude"` and no `anthropic_base_url`, raise `ProviderError(f"{provider} has no anthropic_base_url; Claude Code is not supported")`. Keep the existing key check before any write.

- [ ] **Step 3: Implement `--add` for Qwen and MiMo**

- Qwen: append/update the `modelProviders.openai[]` entry `{id: model, name: spec["name"], envKey: spec["env_key"], baseUrl: spec["openai_base_url"]}`. Do **not** set `security.auth.selectedType` or `model.name`.
- MiMo: append/update `provider.<id>` with `name`, `npm="@ai-sdk/openai-compatible"`, `options.baseURL`, `options.apiKey="{file:~/.config/secrets/<key_file>}"`, and the model entry with `limit.context`. Do **not** set the top-level `model`.
- Both must preserve every unrelated key and use `save()`.

- [ ] **Step 4: Make Codex definition shared by activation and `--add`**

Add `define_codex_provider(provider, spec, model, context, home) -> None`:
- In `~/.codex/config.toml`, insert or replace the marker block for this provider with `[model_providers.<provider>]`, `name`, `base_url`, `wire_api="responses"`, and `[model_providers.<provider>.auth]` (`sh -c cat "$HOME/.config/secrets/<key_file>"`). Remove a legacy `hdf_<provider>` marker block with the same provider.
- If an unmarked `[model_providers.<provider>]` table already exists (for example `tokenharbor` from the old tracked source), remove it and its contiguous `[model_providers.<provider>.*]` sub-tables first. Never emit two tables with the same name; re-parse with `tomllib` before writing.
- Write/refresh `~/.codex/<provider>.config.toml` with root `model`, `model_provider = "<provider>"`, `model_context_window`, and the same provider/auth tables (so `codex --profile <provider>` works). Validate with `tomllib`.
- `--add codex` calls only this function (no root change in the base config).
- Activation calls it, then sets base root `model`, `model_provider = "<provider>"`, `model_context_window` before the first table, removing any previous values. Remove the legacy `hdf_` block for the same provider on activation.

- [ ] **Step 5: Verify in a sandboxed repo + HOME**

With a provider id `my-gateway` in the temp catalog:
- `my-gateway-codex` → root `model_provider = "my-gateway"`, provider table present, profile file valid.
- `--add my-gateway qwen` → entry present, `security.auth`/`model` unchanged.
- `--add my-gateway mimo` → entry present, top-level `model` unchanged.
- Missing key → exit 1 and target files' `sha256sum` unchanged.
- Provider without `anthropic_base_url` + `my-gateway-claude` → clear error, no write.
- Run activation twice → one `[model_providers.my-gateway]` table, one marker block.

- [ ] **Step 6: Commit**

```bash
git add configs/provider-switch/bin/provider-switch
git commit -m "feat(providers): define providers for every supported agent"
```

### Task 6: `providers attach` and bootstrap wiring

**Files:**
- Modify: `scripts/providers`
- Modify: `bootstrap.sh`
- Modify: `README.md` (commands only; full prose in Task 10)

**Interfaces:**
- Consumes: `provider-switch --add`, `PROVIDER_AGENTS`.
- Produces: `scripts/providers attach [--agents LIST] [--dry-run]`; `add-all` becomes a compatible alias.

- [ ] **Step 1: Implement `attach`**

Default agents: `codex,qwen,mimo,commandcode`. Validate every requested agent against `PROVIDER_AGENTS`; allow `opencode` only when named explicitly. For each agent in that order and each provider in catalog order, run `provider-switch --add PROVIDER AGENT` (or print the action under `--dry-run`). Claude prints `claude: use <provider>-claude` and is skipped. Return non-zero if any provider add fails.

- [ ] **Step 2: Keep `add-all` working**

Make `add-all` accept the same `--agents`/`--dry-run` flags and delegate to `attach` with the same default set. Print one deprecation line: `providers: add-all is now attach`.

- [ ] **Step 3: Wire bootstrap**

`step_providers` becomes:
```bash
python3 "$REPO_ROOT/scripts/providers" sync --dry-run
python3 "$REPO_ROOT/scripts/providers" attach --dry-run
python3 "$REPO_ROOT/scripts/providers" apply --dry-run
```
for dry runs, and `sync --apply`, `attach`, `apply` otherwise. `sync --apply` calls `bootstrap.sh --links` internally; this is not recursive because `--links` never runs the providers step.

- [ ] **Step 4: Verify**

In a temp repo/HOME: `attach --dry-run` lists codex/qwen/mimo/commandcode only; `attach` then prove `~/.config/opencode/opencode.json` hash is unchanged and the four agents gained definitions. `add-all --agents codex` still works and prints the deprecation line. Run `bash -n bootstrap.sh scripts/providers` (syntax) and `bash bootstrap.sh --providers --dry-run` in the sandbox (no writes).

- [ ] **Step 5: Commit**

```bash
git add scripts/providers bootstrap.sh README.md
git commit -m "feat(providers): attach providers without touching OpenCode"
```

---

### Task 7: `providers test <id>`

**Files:**
- Modify: `scripts/providers`

**Interfaces:**
- Consumes: `key_path`, `load_catalog`.
- Produces: `scripts/providers test PROVIDER [--timeout SECONDS]`, exit 0 reachable, 1 auth/network failure.

- [ ] **Step 1: Implement**

- Require the key file to be readable and non-empty; otherwise print `missing or empty key: <path>` and exit 1.
- `urlopen(Request(url=spec["openai_base_url"].rstrip("/") + "/models", headers={"Authorization": "Bearer " + key, "User-Agent": "hdf-providers-test"}), timeout=seconds)`.
- `HTTPError 401/403` → `auth failed (HTTP n)`, exit 1. `404/405` → `reachable; /models not available (HTTP n)`, exit 0. Other HTTP status → `reachable (HTTP n)`, exit 0.
- `URLError`/timeout → `unreachable: <reason>`, exit 1.
- Never print the request, headers, key, or response body. Default timeout 15.

- [ ] **Step 2: Verify with local servers**

Start a `python3 -m http.server` on a free port; a provider with that base URL returns 404 and exit 0. Run a one-off handler returning 401; expect exit 1 and the string `auth failed`, with the key value absent from output. Test a missing key file → exit 1, path printed, no value.

- [ ] **Step 3: Commit**

```bash
git add scripts/providers
git commit -m "feat(providers): add a read-only provider connectivity check"
```

---

### Task 8: `providers add` wizard

**Files:**
- Modify: `scripts/providers`

**Interfaces:**
- Consumes: `load_catalog`, `validate_provider`, `render_catalog`, `atomic_write`, `key_path`, `sync`, `attach`.
- Produces: `scripts/providers add [--id --name --anthropic-base-url --openai-base-url --key-file --env-key --model --claude-model --context] [--dry-run] [--yes]`.

- [ ] **Step 1: Implement collection**

- Flags fill values. Any missing value prompts with `input()` only when `sys.stdin.isatty()`; otherwise raise `ProviderError` naming the missing flag.
- `--id` existing → print current values and ask `Update <id>? [y/N]` unless `--yes`.
- Derive defaults: `key_file = <id>.key`, `env_key = <ID>_API_KEY` (uppercase, `-`→`_`), `context = 1048576`.
- Validate **all** values with `validate_provider` before touching disk. Reject a duplicate `env_key` (other than the same provider on update).

- [ ] **Step 2: Write catalog and secrets manifest**

- `render_catalog` preserves existing order; updated entries stay in place; new entries append.
- `atomic_write(CATALOG, text, backup=True)`.
- If `~/.config/secrets/<key_file>` is not already in `manifest/secrets.tsv`, append `~/.config/secrets/<key_file>\t<name> API key` using `atomic_write(..., backup=True)`.
- Under `--dry-run`, print a unified diff of both files and stop.

- [ ] **Step 3: Generate and attach**

Run `sync --apply`, then `attach` with the default agent set. If the key file is missing/empty, print its exact path and exit 1 **after** the catalog/manifest/link writes (the provider is defined but unusable until the key exists).

- [ ] **Step 4: Print next steps**

```
Added <id>. Put the key in ~/.config/secrets/<key_file>.
Test: python3 scripts/providers test <id>
Use:  <id>-<agent>   then   <agent>
Back: default-<agent>
```

- [ ] **Step 5: Verify in a temp repo copy**

- Add `demo` with all flags; expect it in the catalog (parse with `tomllib`), a secrets row, `demo-codex` symlink rows, and `DEMO_API_KEY` in the map.
- Run the same command again with changed `--name` and `--yes`; expect one entry, updated name, no duplicate secrets row.
- Add with `--openai-base-url ftp://x`; expect exit 1 and byte-identical catalog/secrets.
- Add without a key file; expect exit 1 with the path printed and the provider still present.
- Add with no TTY and a missing required flag; expect a clear error, no prompts hang.

- [ ] **Step 6: Commit**

```bash
git add scripts/providers
git commit -m "feat(providers): add a guided provider wizard"
```

### Task 9: Catalog-driven `hdf`

**Files:**
- Modify: `bin/hdf`

**Interfaces:**
- Consumes: `scripts/providers list --tsv`, `scripts/providers add`, `scripts/providers sync --apply`, `official-agents default-all`.
- Produces: menu actions `addprovider`, `sync`, `defaults`; provider menu built from the catalog.

- [ ] **Step 1: Generate the provider menu**

Replace the hardcoded provider words with a dynamic whiptail call. Read `python3 "$ROOT/scripts/providers" list --tsv` with `mapfile`; build `args=("none" "Leave unchanged")`, then append `id` and `name` for each row. Size the menu from the item count (`height = items + 8`, capped at 20; `width = 78`; `list-height = items`, capped at 12) so a longer catalog cannot be clipped. Keep `none` first.

- [ ] **Step 2: Add the three actions**

- `addprovider 'Add or update an API provider'` → run `python3 "$ROOT/scripts/providers" add` **directly** (interactive, not inside `show_output`), then `read -r -p 'Press Enter...'`.
- `sync 'Regenerate provider commands'` → yes/no, then `show_output python3 "$ROOT/scripts/providers" sync --apply`.
- `defaults 'Return all agents to official login'` → yes/no text explicitly says "OpenCode is excluded"; then `show_output "$ROOT/configs/provider-switch/bin/official-agents" default-all`.

- [ ] **Step 3: Update the existing agent reset entry**

Keep `official 'Return an agent to official login'`, but change the call to the new `default-<agent>` names (`default-gemini` included) while keeping `official-agent` as a fallback. Add an `all agents` choice only in the new `defaults` action.

- [ ] **Step 4: Verify with a whiptail stub**

Create a temp `whiptail` executable that logs its arguments and returns non-zero on the first menu (so the loop exits), put it first on `PATH`, and run `hdf`. Expected log contains `addprovider`, `sync`, `defaults`; the provider menu arguments contain every catalog id and display name. Run `bash -n bin/hdf`; run `shellcheck bin/hdf` if available (report, don't fail the task on pre-existing warnings).

- [ ] **Step 5: Commit**

```bash
git add bin/hdf
git commit -m "feat(hdf): drive provider menus from the catalog"
```

---

### Task 10: Tracked official defaults and documentation

**Files:**
- Modify: `configs/agents/codex/config.toml`
- Modify: `README.md`

**Interfaces:**
- Consumes: none.
- Produces: a Codex source config with no active third-party provider; docs for the new command set.

- [ ] **Step 1: Reset the Codex source**

- Remove root `model`, `model_provider`, `model_context_window`.
- Keep `service_tier`, `model_reasoning_effort`, all `[model_providers.*]` definitions, features, memories, MCP, and TUI.
- In `[shell_environment_policy.set]`, remove `ANTHROPIC_*` and `CLAUDE_CODE_MAX_CONTEXT_TOKENS`. Keep `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` and `CLAUDE_CODE_ATTRIBUTION_HEADER`.

- [ ] **Step 2: Update README provider sections**

Cover: `<provider>-<agent>` activates without launching; `default-<agent>` and `default-all` (OpenCode excluded); `providers sync`, `attach`, `add`, `test`; the env map and why Qwen works after activation; the Codex profile behavior; that OpenCode is opt-in. Update the saved-selections paragraph and the "Return to official login" section. Keep legacy command names documented as aliases.

- [ ] **Step 3: Verify**

```bash
python3 -c 'import tomllib; tomllib.load(open("configs/agents/codex/config.toml","rb"))'
grep -nE '^[[:space:]]*(model|model_provider|model_context_window)[[:space:]]*=' configs/agents/codex/config.toml
grep -n 'ANTHROPIC_' configs/agents/codex/config.toml
```
Expected: parse succeeds; both greps return no matches. `python3 scripts/render-codex --dry-run` reports that the live file exists and is left alone.

- [ ] **Step 4: Commit**

```bash
git add configs/agents/codex/config.toml README.md
git commit -m "docs: document official defaults and provider commands"
```

---

### Task 11: Live migration, verification, and PR

**Files:**
- No new files. Operates on live `$HOME` and the branch.

- [ ] **Step 1: Record the OpenCode baseline**

```bash
sha256sum ~/.config/opencode/opencode.json
```
Expected: `c876c5826fe59c837f0b6198a5b5eb3995065d84bf1f006dc55e183a4c54ec89`. Save it for the final check.

- [ ] **Step 2: Sync and link**

```bash
python3 scripts/providers sync --apply
bash bootstrap.sh --links
```
Expected: all generated commands resolve under `~/.local/bin`; `~/.config/hdf/providers.map` is mode 600.

- [ ] **Step 3: Return live agents to official defaults**

```bash
configs/provider-switch/bin/official-agents default-all
```
Expected: no `model`/`model_provider`/`ANTHROPIC_*` overrides remain in Claude, Codex, Qwen, Command Code, or MiMo; provider definitions and keys remain. Then:
```bash
sha256sum ~/.config/opencode/opencode.json
```
Must equal Step 1 exactly.

- [ ] **Step 4: Verify commands and connectivity**

```bash
command -v default-codex tokenrouter-opencode hcnsec-codex 2>/dev/null
python3 scripts/providers list
python3 scripts/providers test tokenrouter
python3 scripts/providers test hcnsec
```
`test` failures caused by missing keys are reported, not forced; never print a key. Confirm `<provider>-<agent>` commands exist for every catalog provider and supported agent.

- [ ] **Step 5: Final diff, commit, push, PR**

```bash
git status --short
git diff --stat
git push origin feat/hcnsec-proxy-autostart
gh pr view 1 --json state,url
```
Expected: only intended files changed; no `*.key`, no OpenCode config, no backups tracked. Report the PR URL. Do not merge: CI and the user decide.

---

## Self-Review Notes

- Spec coverage: official baseline (Tasks 5, 10, 11), `<provider>-<agent>` (Tasks 3, 5), `default-*` (Task 2), catalog single source (Tasks 1, 3, 9), wizard (Task 8), hdf entry (Task 9), env-key agents (Tasks 4, 5), OpenCode exception (Tasks 2, 6, 11), test/idempotency (Tasks 3, 7), docs (Task 10).
- Every task ends with a runnable check and a commit; no task depends on an undefined name from another task.
- Review Focus items map to Task 1 (malformed catalog), Task 2 (OpenCode hash, idempotency), Task 3 (foreign symlinks, idempotency), Task 5 (hyphen ids, missing key), Task 6 (OpenCode exclusion).

