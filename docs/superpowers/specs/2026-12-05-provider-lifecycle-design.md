# Provider lifecycle and one-command activation — Design

Date: 2026-12-05
Status: Proposed (awaiting human approval)
Related: `2026-12-03-multi-provider-and-proxy-autostart-design.md`

## Intent

Every coding agent starts at its **official default** (its own login/subscription).
Every configured API provider is **one command away**: run `tokenrouter-opencode`,
then run `opencode`; run `hcnsec-codex`, then run `codex`. Going back is
`default-<agent>` (for example `default-codex`). Adding a new provider is a guided
operation, and all commands, links, and environment wiring are generated from one
catalog instead of being edited by hand.

OpenCode must not be touched by bulk operations. The user is talking through
OpenCode while this work happens, and its current configuration is theirs.

## Why

Providers change often. Today each new provider needs manual edits in
`providers/catalog.toml`, `manifest/secrets.tsv`, `manifest/links.tsv`,
`bin/hdf`, and per-agent quirks. The user plans to add more providers; the
current flow is error-prone and easy to leave half-wired.

The desired mental model is small:

```text
provider-agent   → activate that provider for that agent
agent            → start the agent (already configured)
default-agent    → return that agent to its official login
```

## Goals

- G1. All agents (Claude Code, Codex, OpenCode, Qwen Code, Command Code, MiMo
  Code, Gemini CLI) default to official login after migration.
- G2. Every catalog provider has a `<provider>-<agent>` command for every agent
  that supports it.
- G3. `default-<agent>` and `default-all` remove third-party selectors without
  deleting provider definitions or credentials.
- G4. `providers/catalog.toml` is the single source of truth for provider
  metadata; command links and the shell environment map are generated from it.
- G5. Adding a provider is one wizard (`providers add`), available from the
  terminal and from `hdf`.
- G6. Activation is idempotent, atomic, and fails before writing if the key is
  missing or the config is malformed.
- G7. No key value is ever written to the repo, printed, or logged.
- G8. OpenCode is excluded from bulk attach/default operations; explicit
  `*-opencode` and `default-opencode` commands still exist.

## Non-goals

- Changing the Claude Desktop Token Harbor proxy or its systemd unit.
- Provider switching for Gemini CLI (no catalog support; official only).
- A provider-removal UI.
- Automatic live inference tests in CI or bootstrap.
- Storing credentials in `opencode.json`, `settings.json`, or the repo.
- Reworking the `scripts/providers set/apply` selection registry; it stays as a
  scripting interface.

## Anti-goals

- A bulk command that silently rewrites OpenCode.
- A command that prints a key, or writes one into tracked files.
- Provider commands that require editing a manifest by hand.
- Silent fallback to a different provider when a key is missing.
- Partial writes that leave a config half-switched.

## Current state (recon)

What exists and works:

- `providers/catalog.toml` already lists Token Harbor, Openference, OpenRouter,
  TokenRouter, and HCN Sec with base URLs, key file, env key, model, and
  context.
- `configs/provider-switch/bin/provider-switch` resolves `<provider>-<agent>`
  from `argv[0]`, writes atomically with timestamped backups, preserves
  unrelated settings, and reloads OpenCode after an OpenCode switch.
- `configs/provider-switch/bin/official-agents` clears known third-party
  selectors for all agents.
- `scripts/providers` has `list`, `set`, `apply`, and `add-all`.
- `configs/agents/opencode/opencode.json` already defines all five providers in
  the OpenCode v2 `providers` format and uses `{file:...}` substitutions.

Gaps this design closes:

1. `manifest/links.tsv` hardcodes every `<provider>-<agent>` link; adding a
   provider means editing it by hand, and `lib/link.sh` never removes stale
   links.
2. `bin/hdf` hardcodes the provider list; it does not read the catalog.
3. There is no `default-<agent>` command; only `official-agent <name>`.
4. `scripts/providers add-all` only supports Claude, Codex, OpenCode, and
   Command Code, and its Codex path writes `~/.codex/<provider>.config.toml`
   profile files while normal activation writes root keys in
   `~/.codex/config.toml`. Two different mechanisms exist.
5. Qwen Code reads its key from the environment (`envKey`), but only Token
   Harbor and CodeCraft keys are exported by the shell configs.
6. The tracked `configs/agents/codex/config.toml` still selects Token Harbor
   and injects `ANTHROPIC_*` variables through
   `[shell_environment_policy.set]`, so a fresh machine would re-create a
   third-party default for Claude.
7. `official-agents` treats `default-*` as an unknown command name.
8. The wizard promised by Option A does not exist.

## Approaches considered

### A. Catalog + generation + shared wizard (chosen)

Keep `providers/catalog.toml` as the only provider registry. A shared Python
library loads it. `scripts/providers sync` regenerates a marked block of
command links and a private environment map. `scripts/providers add` appends to
the catalog, adds the secrets row, syncs, and attaches. `bin/hdf` reads the
catalog.

Trade-offs: one canonical place, no manual manifest edits, easy to test by
copying the repo. Cost: the sync step must handle stale links carefully.

### B. One TOML file per provider

Drop `providers/<id>.toml` files and have bootstrap discover them.

Trade-offs: adding a provider is literally dropping a file, but the catalog
loader, duplicates, ordering, and validation all become more complex. It also
does not solve command generation by itself.

### C. Documentation and checklist only

Document the manual edits.

Trade-offs: least code, most human error. Rejected because the user plans to
add several providers and explicitly asked for an easy path.

## Design

### 1. Catalog schema

`providers/catalog.toml` keeps one `[providers.<id>]` table per provider:

```toml
[providers.<id>]
name = "Display Name"
anthropic_base_url = "https://gateway.example"      # optional; enables <id>-claude
openai_base_url = "https://gateway.example/v1"      # required
key_file = "<id>.key"                               # basename only
env_key = "<ID>_API_KEY"                            # used by Qwen
model = "vendor/model-id"                           # OpenAI-compatible model id
claude_model = "vendor/claude-id"                   # optional; defaults to model
context = 131072
```

Rules:

- `<id>` matches `^[a-z][a-z0-9-]{0,31}$` and is not reserved
  (`default`, `official`, `openai`, `provider-switch`, `hdf`, `none`).
- `key_file` is a basename matching `^[A-Za-z0-9][A-Za-z0-9._-]*$`; the real
  path is always `~/.config/secrets/<key_file>`.
- `openai_base_url`, `key_file`, `env_key`, `model`, and `context` are
  required. `anthropic_base_url` is optional; without it `<id>-claude` fails
  with a clear error.
- URLs must be `http://` or `https://`. Codex uses the OpenAI base URL and
  always `wire_api = "responses"` (the only value Codex 0.173.0 accepts).
- `context` is an integer between 1024 and 10000000.

Existing five providers are already valid under this schema.

### 2. Command model

| Command | Meaning |
|---|---|
| `<provider>-<agent>` | Ensure the provider is defined for that agent, then select it. Does **not** start the agent. |
| `default-<agent>` | Remove that agent's third-party selectors; keep definitions and credentials. |
| `default-all` | Same for every agent **except OpenCode**; `--include-opencode` opts in. |
| `providers attach` | Define every catalog provider for the selected agents without selecting one. |
| `providers apply` | Apply saved selections from `providers/agents.toml` (unchanged). |
| `providers sync` | Regenerate command links and the environment map from the catalog. |
| `providers add` | Interactive wizard (also scriptable with flags). |
| `providers test <id>` | Read-only credential/endpoint check; never prints the key. |

Supported provider agents: `claude`, `codex`, `opencode`, `qwen`,
`commandcode`, `mimo`. Gemini is official-only.

### 3. Activation matrix

| Agent | Where the provider is defined | What activation changes | What `default-<agent>` removes |
|---|---|---|---|
| Claude Code | `~/.claude/settings.json` | `apiKeyHelper`, `env.ANTHROPIC_*` (base URL + four model vars + context), `model` | Same keys only; unrelated `CLAUDE_CODE_*` kept |
| Codex | `~/.codex/config.toml` | `[model_providers.<id>]` block, root `model`, `model_provider`, `model_context_window`; refreshes `<id>.config.toml` profile for `--profile` use | Root `model`, `model_provider`, `model_context_window`, `model_max_output_tokens`; provider blocks stay |
| OpenCode | `~/.config/opencode/opencode.json` | `providers.<id>` entry and top-level `model` | `model` when it starts with a third-party id; `providers.<id>` stays. Reloads OpenCode |
| Qwen Code | `~/.qwen/settings.json` | `modelProviders.openai` entry, `security.auth.selectedType = "openai"`, `model.name` | `security.auth.selectedType`, `model.name`; entries stay |
| Command Code | `~/.commandcode/providers.json` + `config.json` | Provider entry and `model = "<id>/<model>"` | `model` when it starts with a third-party id |
| MiMo Code | `~/.config/mimocode/mimocode.json` | `provider.<id>` entry and `model = "<id>/<model>"` | `model` when it starts with a third-party id; provider entry stays |
| Gemini CLI | — | Not supported; official login only | No-op with a clear message |

Codex note: `--profile` layers `$CODEX_HOME/<name>.config.toml` on top of the
base config (official Codex behavior). Activation writes both the base provider
block and the profile file so `codex` and `codex --profile <id>` both work.
`wire_api = "responses"` is hardcoded because Codex 0.173.0 removed `"chat"`.

### 4. Generated command links

`scripts/providers sync` owns one marked block in `manifest/links.tsv`:

```text
# >>> generated provider commands (scripts/providers sync) >>>
configs/provider-switch/bin/provider-switch	~/.local/bin/<provider>-<agent>
...
configs/provider-switch/bin/official-agents	~/.local/bin/default-<agent>
configs/provider-switch/bin/official-agents	~/.local/bin/default-all
# <<< generated provider commands <<<
```

Sync procedure:

1. Read and validate the catalog.
2. Drop the old marker block and any non-block rows whose target matches
   `~/.local/bin/<provider>-<agent>` or `~/.local/bin/default-*` for a known
   agent/provider, so duplicates cannot accumulate.
3. Append a freshly generated block in catalog order.
4. Write atomically with a backup.
5. Write the environment map (below).
6. Prune stale links in `~/.local/bin`: remove a symlink only if its resolved
   target is this repo's `provider-switch` or `official-agents` and its
   basename is not in the desired set. Never touch symlinks to other files.
7. With `--apply`, run `bootstrap.sh --links` to create the links. This is
   safe: `--links` never re-enters the providers step.

`sync` is idempotent: a second run produces byte-identical files and no link
changes.

### 5. Environment map for env-key agents

Qwen Code (and any future env-key agent) needs `process.env[envKey]`. Sync
writes `~/.config/hdf/providers.map` (mode 600), one line per provider:

```text
ENV_KEY<TAB>/home/user/.config/secrets/<key_file>
```

The map contains paths, not secrets. `configs/shells/providers-env.sh` reads
it, reads each key file, and exports non-empty values. It is sourced from
`bashrc`, `zshrc`, and `profile`; `configs/nushell/env.nu` parses the same map
with `load-env`.

This removes the hand-written CodeCraft/Token Harbor export blocks and makes
`tokenrouter-qwen` work after `tokenrouter-qwen` + `qwen`.

### 6. Adding a provider

`scripts/providers add` flow:

1. If the id exists, show current values and ask to update.
2. Collect: id, display name, Anthropic base URL (blank = no Claude support),
   OpenAI base URL, key file, env key, default model, Claude model, context.
   Flags mirror every prompt (`--id`, `--name`, `--anthropic-base-url`,
   `--openai-base-url`, `--key-file`, `--env-key`, `--model`, `--claude-model`,
   `--context`); prompts are used only for missing values.
3. Validate everything before writing. Reject duplicate env keys, reserved
   ids, path separators, empty models, and non-http(s) URLs.
4. Back up and atomically rewrite `providers/catalog.toml` in a canonical
   format (header comment + sorted-by-insertion blocks).
5. Add `~/.config/secrets/<key_file>` to `manifest/secrets.tsv` if missing.
6. Run `sync --apply` (commands + env map).
7. Run `attach` for `codex,commandcode,qwen,mimo` (OpenCode is opt-in).
8. If the key file is missing or empty, print the exact path and stop with a
   non-zero status after the provider is added. The provider is usable once
   the key exists.
9. Print next steps: `providers test <id>`, `<id>-<agent>`, `<agent>`.

### 7. `hdf` integration

`bin/hdf` keeps the same look and gains:

- **Add or update provider** → `providers add`.
- **Sync provider commands** → `providers sync --apply`.
- **Set agent to official default** → `default-<agent>`; the agent menu is
  static (seven known agents).
- **Default all agents** → `default-all` (OpenCode excluded, with a note).
- The provider menu is generated from `providers list --tsv` instead of the
  hardcoded five.

`show_output` already captures stdout/stderr in a whiptail box; it is reused.

### 8. Official defaults and migration

Tracked configs must represent official defaults:

- `configs/agents/claude/settings.json`: reset (no `apiKeyHelper`, no
  `ANTHROPIC_*`, no `model`).
- `configs/agents/codex/config.toml`: remove root `model`, `model_provider`,
  `model_context_window`, and the `[shell_environment_policy.set]` Anthropic
  block; keep provider blocks, MCP, TUI, memories.
- `configs/agents/qwen/settings.json`: reset (`security.auth` empty, `model`
  empty); provider entries stay.
- `configs/agents/commandcode/config.json`: no third-party `model`; provider
  registry stays in `providers.json`.
- `configs/agents/mimo/mimocode.json`: no `model`; provider entry stays.
- `configs/agents/opencode/opencode.json`: **not touched**.

Migration runs `default-all` on the live machine (OpenCode excluded), then
verifies the OpenCode file hash is unchanged.

### 9. Security and failure handling

- All writes go through a temp file + `os.replace`; targets keep their mode.
- Existing files are backed up with a timestamped suffix before replacement.
- Catalog and secrets-manifest updates are validated before any write.
- Key values are read into memory only for `test`; output contains status
  codes and counts, never headers or bodies.
- `providers test` uses a 15-second timeout and reports 401/403/404 plainly.
- Missing key, empty key, malformed JSON/TOML, or unsupported agent fails
  before activation writes.
- Pruning only removes symlinks that resolve into this repo's two switcher
  files. Anything else is left alone.

### 10. Compatibility

- `provider-switch PROVIDER AGENT` and `--add PROVIDER AGENT` keep working.
- `official-agent`, `official-agents`, `official-all` keep working as aliases;
  `default-<agent>` and `default-all` are the documented names.
- `providers set` / `providers apply` keep working.
- Legacy launchers (`th-*`, `of-*`, `or-codex`, `tr-codex`, `hcnsec-codex`)
  keep their files; activation also refreshes the Codex profile file so the
  `--profile` based ones keep working.
- Existing OpenCode configuration and any uncommitted user changes are
  preserved.

### 11. Left to the builder

- Exact wizard copy and prompt order (the fields are fixed above).
- Whether `providers add` prints a diff preview before writing (recommended).
- The canonical TOML formatting helper.
- The exact `default-all` confirmation text in `hdf`.

## Official references checked

- Codex `--profile` layers `$CODEX_HOME/<name>.config.toml` on the base config;
  `wire_api = "responses"` is the only accepted value in 0.173.0
  (<https://developers.openai.com/codex/config-advanced#profiles>).
- OpenCode v2 uses `providers`, `package`, `settings`, `models`, top-level
  `model = "<provider>/<model>"`, and supports `{env:...}` / `{file:...}`
  substitution (<https://opencode.ai/docs/providers>, `/docs/config`).
- Claude Code reads `ANTHROPIC_BASE_URL`, `ANTHROPIC_AUTH_TOKEN`,
  `ANTHROPIC_API_KEY`, and `apiKeyHelper`; `env` in settings overrides shell
  exports; one gateway is active at a time
  (<https://code.claude.com/docs/en/llm-gateway-connect>, `/docs/en/settings-reference`).
- Qwen Code reads `modelProviders.<authType>[]` with `id`, `name`, `envKey`,
  `baseUrl`; credentials come from `process.env[envKey]`; selection uses
  `security.auth.selectedType` and `model.name`
  (<https://github.com/QwenLM/qwen-code/blob/main/docs/users/configuration/model-providers.md>).
- MiMo Code uses `provider.<id>.npm/options.baseURL/options.apiKey` and
  `model = "<id>/<model>"`, and accepts `mimocode.json`
  (<https://github.com/xiaomimimo/mimo-code>).
- OpenRouter supports `POST /api/v1/responses`
  (<https://openrouter.ai/docs/api_reference/responses/overview>).
- TokenRouter's public docs advertise `api.tokenrouter.io` / `tokenrouter.me`
  and a `/v1/responses` endpoint. The catalog currently uses
  `api.tokenrouter.com` from the user's working integration; it must be tested
  before changing. `providers test` is the check.
- Command Code's public repository does not document the `providers.json`
  format; the design keeps the format already proven in the live config.

## Decisions for approval

1. `<provider>-<agent>` only activates; it does not launch the agent.
2. Codex activation persists in `~/.codex/config.toml` (plus a profile file),
   so plain `codex` works after the command.
3. OpenCode is excluded from `attach` defaults and from `default-all`;
   explicit `*-opencode` / `default-opencode` still work.
4. `default-all` keeps provider definitions and credentials; it only removes
   active selectors.
5. The wizard lives in `scripts/providers add`; `hdf` calls it. Prompts are
   plain terminal prompts, not nested whiptail forms.
6. Command Code support stays as-is until official documentation exists.
