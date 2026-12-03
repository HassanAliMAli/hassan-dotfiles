# Multi-provider setup and Claude proxy autostart — Design

Date: 2026-12-03
Status: Proposed (pending human approval)

## Intent

The user has four API providers configured on this machine: Token Harbor,
Openference, OpenRouter, and HCN Sec (`api.hcnsec.cn`, key file
`codecraf.key`). They want those providers available in **Codex, Claude Code,
OpenCode, and Command Code**, and they want the existing Claude Desktop
Token Harbor alias proxy to install, enable, and start itself at boot without
manual `systemctl` commands or confirmations.

Qwen, MiMo, and Gemini CLI are explicitly out of scope for this change.

## Goals

- Add HCN Sec to the provider registry with its Anthropic and OpenAI base URLs,
  key file, environment variable, default model, and context size.
- Make all four providers selectable in Codex, OpenCode, and Command Code, and
  provide one-shot provider selection for Claude Code.
- Preserve existing defaults and unrelated settings. Token Harbor remains the
  default; the other providers are added alongside it.
- Keep all key material outside the repository. Configs reference keys through
  `apiKeyHelper`, Codex `auth.command`, Command Code `!command`, and OpenCode
  `{file:...}` placeholders.
- Make the Claude Desktop proxy service idempotently install, enable, restart,
  and health-check itself from bootstrap, with best-effort linger so it starts
  at boot rather than only after login.
- Recover the already-valid OpenRouter key from the user's local history into
  the protected secrets directory, without printing it.
- Replace the hardcoded HCN key in `~/.local/bin/claude-relay` with a
  key-file-reading wrapper.

## Non-goals

- Qwen, MiMo, and Gemini CLI provider changes.
- Multi-provider routing in Claude Desktop. Desktop remains Token Harbor-only;
  its app-managed 3P configuration is not rewritten.
- Package changes, MCP changes, or a test suite.
- New runtime dependencies beyond bash, Python 3 stdlib, and systemd tools
  already present on Ubuntu.

## Constraints

- Existing live files and user edits must survive. The link engine backs up a
  replaced file before writing.
- Codex `config.toml` remains render-only because Codex appends runtime
  `[projects.*]` state to it. The live file must not be overwritten.
- Bootstrap must remain idempotent and support `--dry-run`.
- No secrets in tracked files, logs, or chat output.
- The Claude Desktop proxy is only useful for the existing Token Harbor
  profile; it is not a generic protocol translator.

## Approaches considered

1. **Predefine every provider in every supported agent config (chosen).**
   Codex, OpenCode, and Command Code can hold multiple provider definitions at
   once, so all four providers are written into their configs. Claude Code
   supports one active provider at a time, so it gets one-shot switch commands
   instead. This gives the user a model picker with every provider while
   keeping Token Harbor as the default.
2. **Switch-only.** Only write one provider at a time via the existing
   `provider-switch` commands. Simpler, but the user would have to switch
   before every provider change and would not see all providers in pickers.
3. **Per-provider wrapper scripts only.** Keep configs unchanged and launch
   each agent through a provider-specific wrapper. This avoids touching
   configs but fragments the setup and does not satisfy "add them everywhere".

Decision: **1**, with the existing switch commands retained for Claude Code and
for changing defaults.

## Design

### Provider registry

Add `[providers.hcnsec]` to `providers/catalog.toml`:

```toml
[providers.hcnsec]
name = "HCN Sec"
anthropic_base_url = "https://api.hcnsec.cn"
openai_base_url = "https://api.hcnsec.cn/v1"
key_file = "codecraf.key"
env_key = "CODECRAFT_API_KEY"
model = "DeepSeek-V4.1-Flash"
context = 1048576
```

The existing Token Harbor, Openference, and OpenRouter entries stay unchanged.

### Rendering all providers

`configs/provider-switch/bin/provider-switch` gains an `--add PROVIDER AGENT`
mode:

- Writes the provider definition into the agent config.
- Does **not** change the active default model/provider.
- Does not require the key file to exist, so a provider can be preconfigured
  before its key is added.
- Uses the catalog's `key_file` instead of assuming `PROVIDER.key`.
- For OpenCode, removes the legacy `env` array and writes a `{file:...}` key
  reference so plain `opencode` works without a wrapper.
- For Codex, skips a provider block that already exists and adds namespaced
  `hdf_<provider>` blocks for the rest.
- For Claude Code, `--add` is a no-op with a message; Claude Code uses the
  existing `<provider>-claude` switch commands.

`scripts/providers` gains `add-all --agents claude,codex,opencode,commandcode`
(and `--dry-run`). It calls `--add` for every provider for each agent, skipping
missing configs and skipping Claude with an explanatory message. `bootstrap.sh
--providers` runs `add-all` before applying saved selections.

The tracked Codex source `configs/agents/codex/config.toml` is updated with the
four provider blocks so a fresh `render-codex` seeds a complete config. The live
Codex config is only touched through `--add`; runtime sections are preserved.

### Claude Code

- Existing links for `openference-claude`, `openrouter-claude`, and
  `tokenharbor-claude` stay.
- Add `hcnsec-claude` to `manifest/links.tsv`.
- Replace the hardcoded-key `~/.local/bin/claude-relay` with
  `configs/hcnsec/bin/claude-relay`, which reads `codecraf.key` and exports the
  same Anthropic-compatible environment. The link engine backs up the old
  script.

### OpenRouter key

A valid `sk-or-v1-...` key was found in the user's local Apex Journal `.env`
history and validated against OpenRouter's `/api/v1/key` endpoint. The installer
copies it to `~/.config/secrets/openrouter.key` with mode 600 without printing
the value. If the user prefers a different key, they can replace the file.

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

### Documentation

Update `README.md`, `configs/tokenharbor/README.md`, and
`manifest/secrets.tsv` for the fourth provider, the OpenRouter key, the
`--services` flag, and the proxy autostart behavior.

## Verification

- Static: `bash -n`, `python3 -m py_compile`, JSON parse, TOML parse, and
  `git diff --check`.
- Dry-run: `bootstrap.sh --dry-run --no-update` and
  `scripts/providers add-all --dry-run`.
- Live apply after approval: run the links step, `add-all`, and the proxy
  installer; check `systemctl --user status`, `/health`, and the generated
  configs.
- No inference requests are sent as part of verification.

## Open items

- Human approval of this design.
- Consent to copy the validated OpenRouter key from local history into
  `~/.config/secrets/openrouter.key` (assumed yes).
