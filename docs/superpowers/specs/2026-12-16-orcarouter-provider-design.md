# Add OrcaRouter as a provider — Short design

Date: 2026-12-16

## Intent

Add OrcaRouter to `hassan-dotfiles` so every supported agent can be switched to
it with the existing generated commands. The key already sits at
`~/.config/secrets/orcarouter.key` (outside the repo).

## What already exists

- `providers/catalog.toml` is the single registry.
- `scripts/providers add` validates a provider, writes the catalog row, the
  secrets manifest row, runs `sync`, and attaches the provider to
  `codex,qwen,mimo,commandcode` by default.
- `provider-switch` generates `<provider>-<agent>` commands for the six
  provider agents and `default-<agent>` commands to return to official login.
- OpenCode is excluded from default `attach` by design; the user asked for all
  tools, so OpenCode is attached explicitly.

## Decision (from conversation)

| Choice | Value | Reason |
| --- | --- | --- |
| Gemini CLI | stays official-only | Repo design deliberately excludes Gemini; OrcaRouter supports Gemini but no code change is requested. |
| Default model | `deepseek/deepseek-v4.1-flash-1214-free` | Free tier, 1M context, reasoning + tools, matches the `:free` pattern of the other providers. |
| Claude model | `z-ai/glm-5.3-flash-free` | Free model on the Anthropic protocol; keeps `orcarouter-claude` usable without credits. |

## Checked against the live account (2026-12-16)

- `https://api.orcarouter.ai/v1/models` → HTTP 200 with the supplied key.
- `deepseek/deepseek-v4.1-flash-1214-free` and `z-ai/glm-5.3-flash-free` are
  listed with `pricing.request = "0.000000"`.
- `POST /v1/chat/completions` (OpenAI) with the deepseek free model and
  `POST /v1/messages` (Anthropic) with the GLM free model both reach the
  router and return structured `free_rate_limited` / `err_free_access_denied`
  errors: the account has not linked an established GitHub account and has no
  credits. This is an account-side gate, not a configuration error.
- Paid `anthropic/claude-sonnet-4.6` returns `402 insufficient_user_quota`
  (`err_credit_gate`). No paid model was run.

## Change

1. `providers/catalog.toml`: append `[providers.orcarouter]` with the values
   above, `key_file = "orcarouter.key"`, `env_key = "ORCAROUTER_API_KEY"`,
   `context = 1048576`.
2. `manifest/secrets.tsv`: add `~/.config/secrets/orcarouter.key`.
3. Regenerate `manifest/links.tsv` generated block and `~/.config/hdf/providers.map`
   via `scripts/providers sync --apply`.
4. Attach OrcaRouter to `codex,qwen,mimo,commandcode,opencode`; Claude Code
   gets the `orcarouter-claude` command and keeps its one active provider.
5. Commit on a feature branch and open a PR.

## Not changed

- No key value is written to the repo, logs, or chat.
- OpenCode's active model stays as it is; only the provider definition is added.
- `providers/agents.toml` stays `none` for every agent; nothing is selected
  automatically.
- Gemini CLI stays official-login only.
- No new tests (repo has none; testing is opt-in).

## Known risk

Until the OrcaRouter account links an established GitHub account or adds
credits, free-model requests return 429 `free_rate_limited` and paid models
return 402. The configuration is correct; the account needs that step.
