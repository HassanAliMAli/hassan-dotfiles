# Hassan dotfiles

This repository contains terminal, shell and coding-agent configuration. Many
live files are symlinks into `configs/`; editing those files changes the live
configuration. Review `manifest/links.tsv` before applying it.

`bash bootstrap.sh --dry-run --no-update` previews the setup. To link files
(and create the MCP shims), use `bash bootstrap.sh --links`. Package installs
and updates are separate actions; never run an unrestricted system upgrade.
`bash bootstrap.sh --providers` applies selections in `providers/agents.toml`
explicitly. After links are installed, `hdf` opens a terminal menu for these
operations.

The package manifest covers the shell tools, coding agents and MCP servers.
WezTerm is installed from its apt repository as `wezterm-nightly`; Gemini CLI
remains for API-key/enterprise use while Antigravity CLI (`agy`) is the
individual-account replacement. `scripts/install-mcp` installs the MCP servers
under `~/.local/share/apex-ai` so the shims work on a fresh machine.

## Provider selection

`python3 scripts/providers list` shows registry selections. Set a selection
with `python3 scripts/providers set claude openference`, then preview with
`python3 scripts/providers apply --dry-run` and apply with `python3
scripts/providers apply`. The registry supports Claude Code, Codex, OpenCode,
Qwen, MiMo and Command Code; entries set to `none` are left alone. Gemini uses
personal OAuth and is intentionally not provider-switched. Direct switch
commands below change live settings without changing the registry selection.

`openference-claude`, `openrouter-claude`, and `tokenharbor-claude` select a
provider for new Claude Code sessions. The corresponding `-codex` commands
select a provider for new Codex sessions. These commands change the user
configuration, preserve unrelated settings, and make a private backup before
writing. They do not change an already running session reliably.
`openai-codex` returns Codex to its built-in OpenAI provider using the model
`gpt-6.1-terra`; OpenAI authentication must already be configured.

Each provider needs `~/.config/secrets/PROVIDER.key` containing its key. The
commands reject missing or empty files; they never store key values in the
configuration. Keep the directory private and key files mode 600. OpenRouter
is configured with the fixed free model `recursive/flint-v1.1:free`;
Openference uses `DeepSeek-V4.1-Flash-1017-Free`; Token Harbor uses
`deepseek-v4.1-flash:free`. Model availability, free periods and account
requirements may change. Openference currently requires an eligible plan or
credit balance even for the free model.

Claude Desktop's existing Token Harbor loopback proxy is separate from Claude
Code and is not changed by these commands. OpenCode has its own provider
picker; start `of-opencode` for Openference or `or-opencode` for OpenRouter,
then select the model in `/models`. Corresponding `-opencode` and `-mimo`
commands also set their persistent defaults. Equivalent `-commandcode` commands
configure Command Code. Qwen has a persistent switch; Gemini uses personal OAuth
and is intentionally not provider-switched. Qwen reads the selected provider's
key from the environment variable named by its `envKey`; export it (for example
`OPENFERENCE_API_KEY`) before starting `qwen`.

Codex `config.toml` is rendered, not linked, because Codex appends runtime
sections such as `[projects.*]` to it. `bash bootstrap.sh --providers` (and a
full bootstrap) seeds a missing `~/.codex/config.toml` from the tracked source;
an existing live file is left untouched. Use `python3 scripts/render-codex
--force` only when you intentionally want to replace it after a backup.

The provider selections and CLI compatibility have not been confirmed by a
successful live model request. See `configs/openference/README.md` and
`configs/tokenharbor/README.md` for the earlier profiles and known limits.

Gemini CLI is legacy: Google stopped serving individual accounts on 2026-06-18
and directs users to Antigravity CLI (`agy`). The existing `~/.gemini/settings.json`
is still linked for API-key/enterprise use; install `agy` from the packages
manifest for the replacement CLI. OpenRouter needs
`~/.config/secrets/openrouter.key` before any `openrouter-*` command or
`or-opencode` will work.

## Return to official login

Run `official-all` to clear the known third-party API and model defaults for
Claude Code, Codex, OpenCode, Qwen Code, Command Code and MiMo Code. Gemini's
existing configuration is inspected but left alone. Use `official-agent
claude` (or `codex`, `opencode`, `qwen`, `commandcode`, `mimo`, `gemini`) to
change one agent instead. Review the output: unknown provider selections are
not automatically converted. The command makes a private backup of every
changed file, preserves custom provider definitions, and does not remove API
keys, credentials, sessions, MCP settings or unrelated preferences. It does
not sign in on your behalf. Restart the app, then use its official sign-in
flow; for OpenCode use `/connect` and then `/models`, and for Qwen use `/auth`.

The current shell can still have `ANTHROPIC_*` or `OPENAI_*` overrides, and
project or managed settings can override global settings. The reset command
reports relevant environment variables by name, without printing their values.
Open a clean terminal or unset those variables before signing in. An existing
session can retain its previously selected model until restarted or changed.

Claude Desktop has its own third-party mode and existing Token Harbor proxy;
these commands deliberately do not change Desktop or disable the service. In
Desktop, switch back through its own account/sign-in and third-party inference
settings. Desktop's official account login and each other agent's subscription
must be authenticated interactively by the account owner.

The Token Harbor proxy's user-service definition is tracked in
`configs/tokenharbor/tokenharbor-claude-proxy.service`. On a new machine, after
installing the links and providing the key, run `systemctl --user daemon-reload`
and `systemctl --user enable --now tokenharbor-claude-proxy.service` to start
it at user login. This service only supports the existing Token Harbor Desktop
profile; it is not a generic protocol translator.
