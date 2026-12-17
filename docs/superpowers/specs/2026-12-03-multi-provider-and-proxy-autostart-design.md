# Multi-provider setup and Claude proxy autostart — Design

Date: 2026-12-03 (updated 2026-12-05)
Status: Implemented (2026-12-05); Claude proxy superseded 2026-12-17

> **Status: superseded** by `docs/superpowers/specs/2026-12-17-litellm-proxy-for-claude-design.md` for the Claude proxy; the rest of this document is historical.

## Intent

The user has five API providers configured or requested on this machine:

| Provider | Key file | OpenAI base | Anthropic base | Default model | Context |
|---|---|---|---|---|---|
| Token Harbor | `tokenharbor.key` | `https://tokenharbor.ai/v1` | `https://tokenharbor.ai` | `deepseek-v4.1-flash:free` | 1048576 |
| Openference | `openference.key` | `https://api.openference.com/v1` | `https://api.openference.com` | `DeepSeek-V4.1-Flash-1017-Free` | 1048576 |
| OpenRouter | `openrouter.key` | `https://openrouter.ai/api/v1` | `https://openrouter.ai/api` | `recursive/flint-v1.1:free` | 262144 |
| HCN Sec | `codecraf.key` | `https://api.hcnsec.cn/v1` | `https://api.hcnsec.cn` | `DeepSeek-V4.1-Flash` | 1048576 |
| TokenRouter | `tokenrouter.key` | `https://api.tokenrouter.com/v1` | `https://api.tokenrouter.com` | `deepseek/deepseek-v4.1-flash-1017-free` | 128000 |

They want those providers available in **Codex, Claude Code, OpenCode, and
Command Code**, and they want the existing Claude Desktop Token Harbor alias
proxy to install, enable, and start itself at boot without manual `systemctl`
commands or confirmations.

Qwen, MiMo, and Gemini CLI are explicitly out of scope for this change. Their
existing files, wrappers, and selections are left untouched.

## Goals

- Add HCN Sec and TokenRouter to the provider registry with both protocol base
  URLs, key file, environment variable, default model, and context size.
- Make all five providers selectable in OpenCode and Command Code, and
  available in Codex through one-shot profile files and wrappers.
- Provide one-shot provider selection for Claude Code, which supports one
  active provider at a time.
- Preserve existing defaults, active model choices, and unrelated settings.
  Token Harbor stays the default for a fresh machine; existing live choices
  are not rewritten.
- Keep all key material outside the repository. Configs reference keys through
  `apiKeyHelper`, Codex `auth.command`, Command Code `!command`, and OpenCode
  `{file:...}` placeholders.
- Make the Claude Desktop proxy service idempotently install, enable, restart,
  and health-check itself from bootstrap, with best-effort linger so it starts
  at boot rather than only after login.
- Recover the already-valid OpenRouter key from the user's local history into
  the protected secrets directory, with consent and without printing it.
- Replace the hardcoded HCN key in `~/.local/bin/claude-relay` with a
  key-file-reading wrapper.

## Non-goals

- Qwen, MiMo, and Gemini CLI provider changes.
- Multi-provider routing in Claude Desktop. Desktop remains Token Harbor-only;
  its app-managed 3P configuration is not rewritten.
- Package changes, MCP changes, or a test suite.
- New runtime dependencies beyond bash, Python 3 stdlib, and systemd tools
  already present on Ubuntu.
- Sending inference requests as part of verification.

## Constraints

- Existing live files and user edits must survive. The link engine backs up a
  replaced file before writing.
- Codex `config.toml` remains render-only because Codex appends runtime
  `[projects.*]` state to it. The live base file must not be overwritten.
- Bootstrap must remain idempotent and support `--dry-run`.
- No secrets in tracked files, logs, or chat output.
- The Claude Desktop proxy is only useful for the existing Token Harbor
  profile; it is not a generic protocol translator.
- The user's in-progress OpenCode change (TokenRouter provider, no top-level
  `model`) is user work and is preserved.

## Approaches considered

1. **Provider definitions plus one-shot profiles (chosen).** OpenCode and
   Command Code hold all five provider definitions at once, so their pickers
   show every provider. Codex uses `$CODEX_HOME/<provider>.config.toml` profile
   files, which is the mechanism Codex 0.172 actually supports through
   `--profile`. Claude Code gets one-shot switch wrappers because it only
   supports one active provider. This matches each tool's real capabilities.
2. **Persistent switch only.** Only write one provider at a time through the
   existing `provider-switch` commands. Simpler, but the user would have to
   switch before every provider change and OpenCode/Command Code would not show
   all providers in their pickers.
3. **Per-provider wrapper scripts only.** Keep configs unchanged and launch
   each agent through a provider-specific wrapper. This avoids touching
   configs but fragments the setup and does not satisfy "add them everywhere".

Decision: **1**, with the existing persistent switch commands retained for
changing defaults and for Claude Code.

## Design

### Provider registry

Add `[providers.hcnsec]` and `[providers.tokenrouter]` to
`providers/catalog.toml` with the values in the table above. The existing
Token Harbor, Openference, and OpenRouter entries stay unchanged. Add
`tokenrouter.key` to `manifest/secrets.tsv`; the other four keys are already
listed.

### Shared provider-switch changes

`configs/provider-switch/bin/provider-switch` currently derives the key path as
`<provider>.key`. Change every key lookup and key reference to use the
catalog's `key_file`, so HCN Sec reads `codecraf.key` instead of a nonexistent
`hcnsec.key`. This affects the existing switch commands, Claude Code
`apiKeyHelper`, Command Code `!command`, OpenCode `{file:...}`, Codex profile
auth, and the key-presence check.

Add an `--add PROVIDER AGENT` mode:

- Writes or updates the provider definition without changing the active model
  or default provider.
- Does not require the key file to exist, so a provider can be preconfigured
  before its key is added.
- Is idempotent; an unchanged file is left byte-for-byte alone, and a changed
  file gets a private backup before writing.
- For OpenCode, writes the provider under `providers`, removes the legacy
  `env` array, and writes `settings.apiKey` as
  `{file:~/.config/secrets/<key_file>}`. It does not add or change the
  top-level `model`.
- For Command Code, writes the provider under `provider` in
  `~/.commandcode/providers.json` with
  `apiKey = "!cat ~/.config/secrets/<key_file>"`. It does not change
  `~/.commandcode/config.json`'s model.
- For Codex, writes `~/.codex/<provider>.config.toml` with the model,
  `model_provider`, context window, provider block, and `auth.command`. It does
  not touch `~/.codex/config.toml`.
- For Claude Code, `--add` is a no-op with a message; Claude Code uses the
  existing `<provider>-claude` switch commands.

### Provider registry CLI

`scripts/providers` gains `add-all`:

```
python3 scripts/providers add-all [--agents codex,opencode,commandcode] [--dry-run]
```

It calls `provider-switch --add` for every catalog provider and every requested
agent. Claude is skipped with an explanatory message. Defaults are
`codex,opencode,commandcode`. Qwen, MiMo, and Gemini are not included.

`bootstrap.sh --providers` runs `add-all` before applying saved selections.
`scripts/providers apply` keeps its existing behavior; its key check already
uses `key_file`, and the provider-switch fix makes the actual switch consistent.

### OpenCode

The tracked `configs/agents/opencode/opencode.json` is the live file through a
symlink. Preserve the user's current state: TokenRouter provider present, no
top-level `model`. Add the HCN Sec provider and normalize all five key
references to `{file:...}`:

- `openrouter` -> `openrouter.key`
- `openference` -> `openference.key`
- `tokenharbor` -> `tokenharbor.key`
- `tokenrouter` -> `tokenrouter.key`
- `hcnsec` -> `codecraf.key`

Remove the `env` arrays. Do not add a top-level `model`; OpenCode keeps using
the user's last selection. All five providers appear in `/models`.

### Command Code

Add all five providers to `configs/agents/commandcode/providers.json` with
their OpenAI base URLs, key commands, model, and context window. Keep
`configs/agents/commandcode/config.json`'s existing model (Token Harbor) and
`localOnly` setting unchanged. All five appear in Command Code's model picker.

### Codex

Codex 0.172 layers `$CODEX_HOME/<name>.config.toml` when launched with
`--profile <name>`; `[profiles.*]` inside the base file is not the mechanism.
Therefore:

- `provider-switch --add <provider> codex` writes
  `~/.codex/<provider>.config.toml` for all five providers. Each file is
  self-contained: model, `model_provider`, context window, provider block, and
  `auth.command` that reads the catalog key file.
- `~/.codex/config.toml` is not touched. Existing `[projects.*]` and other
  runtime state survive.
- `th-codex` keeps working through `--profile tokenharbor`. Add `or-codex`,
  `hcnsec-codex`, and `tr-codex` wrappers that exec
  `codex --profile <provider>`. `of-codex` keeps its existing inline behavior.
- The tracked base source `configs/agents/codex/config.toml` stays as the
  Token Harbor default. No provider blocks are added to it.

### Claude Code

- Existing links for `openference-claude`, `openrouter-claude`, and
  `tokenharbor-claude` stay.
- Add `hcnsec-claude` and `tokenrouter-claude` switch links.
- The switch commands use the catalog key file; HCN Sec uses `codecraf.key`.
- Replace the hardcoded-key `~/.local/bin/claude-relay` with
  `configs/hcnsec/bin/claude-relay`, which reads `codecraf.key` and exports the
  same Anthropic-compatible environment. The link engine backs up the old
  script. The default model becomes `DeepSeek-V4.1-Flash` (the old
  `DeepSeek-V4-Pro` is not in the current HCN catalog).
- TokenRouter's Claude Code profile uses
  `https://api.tokenrouter.com` without `/v1`, as its documentation requires.

### OpenRouter key

A valid `sk-or-v1-...` key was found in the user's local Apex Journal `.env`
history and validated against OpenRouter's `/api/v1/key` endpoint. With the
user's consent, copy it once to `~/.config/secrets/openrouter.key` with mode
600, without printing the value. This is a one-time migration, not a bootstrap
step; the repository never reads editor history. If the user prefers a
different key, they replace the file themselves.

### Claude Desktop proxy autostart

Add `scripts/install-claude-proxy`:

- Checks that user systemd is available and the unit is linked.
- Runs `systemctl --user daemon-reload`.
- Runs `systemctl --user enable tokenharbor-claude-proxy.service`.
- Restarts the service so a changed unit or proxy source takes effect.
- Best-effort `loginctl enable-linger "$USER"`; if polkit refuses, logs a
  warning and continues.
- Polls `http://127.0.0.1:8787/health` and reports `key_readable`.
- Supports `--dry-run` and `--no-linger`.

`bootstrap.sh` gains a services step that runs after links (and on a full
bootstrap), plus a `--services` flag. `bin/hdf` gains a proxy menu entry.

The unit file is hardened to tolerate a missing key file:
`ReadOnlyPaths=-%h/.config/secrets/tokenharbor.key`. The proxy still starts if
the key is absent and reports `key_readable: false`; requests fail until the key
is added.

Claude Desktop's app-managed 3P configuration is not rewritten. The existing
applied profile keeps working; a fresh machine still needs the one-time
Developer Mode / Third-Party Inference setup documented in
`configs/tokenharbor/README.md`.

### Wrappers and links

Add to `manifest/links.tsv`:

- `configs/hcnsec/bin/claude-relay` -> `~/.local/bin/claude-relay`
- `hcnsec-{claude,opencode,commandcode}` switch links
- `tokenrouter-{claude,codex,opencode,commandcode}` switch links
- `or-codex`, `hcnsec-codex`, and `tr-codex` profile wrappers
  (`hcnsec-codex` is the profile wrapper, not a persistent switch)

The existing `openrouter-*`, `openference-*`, and `tokenharbor-*` links stay.
`bin/hdf` gains HCN Sec and TokenRouter in its provider menu.

### Documentation

Update `README.md`, `configs/tokenharbor/README.md`, and
`manifest/secrets.tsv` for the fifth provider, the OpenRouter key, the
`--services` flag, the Codex profile mechanism, and the proxy autostart
behavior. Add short provider notes for HCN Sec and TokenRouter.

## Verification

- Static: `bash -n`, `python3 -m py_compile`, JSON parse, TOML parse, and
  `git diff --check`.
- Dry-run: `bootstrap.sh --dry-run --no-update`,
  `scripts/providers add-all --dry-run`, and
  `scripts/install-claude-proxy --dry-run`.
- Live apply: ran the links step, `--providers`, and `--services`; checked
  `systemctl --user status`, `/health`, and the generated configs.
- `opencode debug config` resolved all five providers with masked keys after
  `opencode reload`.
- Codex profile files parse; the Codex 0.173 reference confirms
  `model_providers.<id>.auth.args`, `timeout_ms`, `refresh_interval_ms`, and
  `wire_api = "responses"` are supported. No inference request was sent.
- The OpenRouter key was already present in `~/.config/secrets/openrouter.key`,
  had mode 600, and validated against `/api/v1/key`; the value was not printed.
- No inference requests are sent as part of verification.

## Open items

- TokenRouter's Anthropic-compatible endpoint has not been verified end-to-end
  with an inference request; only its `/v1/models` endpoint was checked.
- Live inference through any of the five providers remains unverified.
- Codex 0.173 only supports `wire_api = "responses"`. Providers that expose only
  Chat Completions will reject Codex requests even though the profile parses.
- If `loginctl enable-linger` is refused by polkit, the proxy starts after
  login instead of at boot; the installer reports this as a warning.
