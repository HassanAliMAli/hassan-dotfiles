# TokenRouter profiles

TokenRouter is available alongside the other providers through the shared
provider registry. Its key lives in `~/.config/secrets/tokenrouter.key`
(directory mode 700, file mode 600); do not put it in this repository.

| Setting | Value |
| --- | --- |
| OpenAI base URL | `https://api.tokenrouter.com/v1` |
| Anthropic base URL | `https://api.tokenrouter.com` (Claude Code appends `/v1/messages`) |
| Default model | `deepseek/deepseek-v4.1-flash-1017-free` |
| Claude Code model | `anthropic/claude-sonnet-4.6` |
| Context window | 128000 |

Commands after `bash bootstrap.sh   # choose 2 for links`:

- `tokenrouter-claude` switches Claude Code to TokenRouter. The configured
  Claude model requires account access.
- `tokenrouter-codex` switches the persistent Codex provider, while
  `tr-codex` launches `codex --profile tokenrouter` without changing the base
  `~/.codex/config.toml`.
- `tokenrouter-opencode` switches the persistent OpenCode provider; TokenRouter
  is also predefined in the OpenCode model picker.
- `tokenrouter-commandcode` switches the persistent Command Code provider;
  TokenRouter is also predefined in `~/.commandcode/providers.json`.

The OpenAI-compatible `/v1/models` endpoint was checked. The Anthropic-compatible
`/v1/messages` path and live inference have not been verified end-to-end. Codex
0.173 requires a Responses API implementation; if TokenRouter only exposes Chat
Completions, the `tokenrouter` Codex profile will not work even though it parses.
