# Provider switching

> Moved from the README. The short version is in the
> [README](../../README.md#what-you-get); this page is the full reference.
> Provider commands, the catalog, saved selections and returning to official login.

Provider commands are generated from `providers/catalog.toml`. Each `<provider>-<agent>` command updates the persistent settings used by the next session; it does not launch the agent:

```bash
litellm-claude
claude

litellm-codex
codex
```

The pattern exists for `claude`, `codex`, `opencode`, `qwen`, `mimo` and `commandcode` with every catalog provider. HCN Sec reads `codecraf.key`; the other providers use `<provider>.key`. These commands change live user settings, preserve unrelated settings and make private backups. Restart an existing session to pick up changes. `openai-codex` selects the built-in OpenAI provider and still requires OpenAI authentication.

Provider keys are loaded from `~/.config/hdf/providers.map`, which `scripts/providers sync` writes with mode 600. Both POSIX shells and Nushell read it at startup and never overwrite a value already set in the environment. That map is how Qwen gets the `envKey` it needs after, for example, `tokenrouter-qwen`, without exporting the key separately.

OpenCode is deliberately opt-in: `providers attach` defaults to Codex, Qwen, MiMo and Command Code, and `<provider>-opencode` is generated but only changes OpenCode when you run it. `official-all` still resets OpenCode for backward compatibility; `default-all` does not.

TokenRouter defaults to `anthropic/claude-sonnet-4.6` for Claude Code and `deepseek/deepseek-v4.1-flash-1017-free` for other agents. The Claude model requires account access; it was not listed by the checked account. Model availability and charges depend on your account. For Codex and other agents, validate compatibility and account access before relying on the selected model.

Switch commands also write `~/.codex/<provider>.config.toml`, so `codex --profile <provider>` launches that provider without changing the active model. `providers attach` writes those profiles without selecting one. The older one-shot wrappers remain:

```bash
litellm-codex  # LiteLLM proxy (100MilionSeek) profile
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
# or: litellm-opencode / th-opencode
```

Run `/models` in OpenCode to choose a model; use `/connect` to add a provider when needed. The launch-specific wrappers are distinct from the persistent `openference-opencode` and `litellm-opencode` switch commands.

The tracked defaults currently name `DeepSeek-V4.1-Flash-1017-Free` for Openference, `deepseek-v4.1-flash-free` for LiteLLM (`claude-100milionseek` for Claude Code), `deepseek-v4.1-flash:free` for Token Harbor, `DeepSeek-V4.1-Flash` for HCN Sec and `deepseek/deepseek-v4.1-flash-1017-free` for TokenRouter. OrcaRouter uses `deepseek/deepseek-v4.1-flash-1214-free` for OpenAI-protocol agents and `z-ai/glm-5.3-flash-free` for Claude Code, both Anthropic-protocol models; its free tier returned `429 free_rate_limited` (`err_free_access_denied`) for the checked account until it links an established GitHub account or adds credits, and the paid models returned `402 insufficient_user_quota`. Confirm the model and account access with the provider before use. Provider settings and agent compatibility have **not** been verified by a successful live inference request.

## Provider catalog and saved selections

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
