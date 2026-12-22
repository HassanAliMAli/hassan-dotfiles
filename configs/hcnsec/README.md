# HCN Sec profiles

HCN Sec is available alongside the other providers through the shared
provider registry. Its key lives in `~/.config/secrets/codecraf.key` (directory
mode 700, file mode 600); do not put it in this repository.

| Setting | Value |
| --- | --- |
| OpenAI base URL | `https://api.hcnsec.cn/v1` |
| Anthropic base URL | `https://api.hcnsec.cn` (Claude Code appends `/v1/messages`) |
| Default model | `DeepSeek-V4.1-Flash` |
| Context window | 1048576 |

Commands after `bash bootstrap.sh   # choose 2 for links`:

- `hcnsec-claude` switches Claude Code to HCN Sec and starts a new session.
- `hcnsec-codex` launches `codex --profile hcnsec` without changing the base
  `~/.codex/config.toml`.
- `hcnsec-opencode` switches the persistent OpenCode provider; HCN Sec is also
  predefined in the OpenCode model picker.
- `hcnsec-commandcode` switches the persistent Command Code provider; HCN Sec is
  also predefined in `~/.commandcode/providers.json`.
- `claude-relay` is a process-only Claude Code wrapper that reads
  `codecraf.key` and exports the Anthropic-compatible environment.

The OpenAI-compatible `/v1/models` endpoint was checked. The Anthropic-compatible
`/v1/messages` path and live inference have not been verified end-to-end. Codex
0.173 requires a Responses API implementation; if HCN Sec only exposes Chat
Completions, the `hcnsec` Codex profile will not work even though it parses.
