# LiteLLM proxy

> Moved from the README. The short version is in the
> [README](../../README.md#what-you-get); this page is the full reference.
> The local proxy in front of Token Harbor and 100MilionSeek.

One loopback LiteLLM instance on `127.0.0.1:8787` fronts 100MilionSeek for
every agent, so there is one place the key lives and one place a provider is
swapped:

| Client | Asks for | Upstream |
| --- | --- | --- |
| Claude Desktop (3P gateway) | `claude-100milionseek` | 100MilionSeek, bridged from its OpenAI API |
| Claude Code | `claude-100milionseek` | 100MilionSeek, bridged from its OpenAI API |
| OpenCode (default model) | `litellm/deepseek-v4.1-flash-free` | the same proxy, OpenAI-compatible alias |
| Content Integrity MCP | `deepseek-v4.1-flash-free` | the same proxy — AI-text judgement and explanations |

Desktop's 3P profile only accepts Anthropic-shaped ids, which is why the
`claude-100milionseek` alias exists. OpenCode's default is set in
`configs/agents/opencode/opencode.json` (`model`); `scripts/providers apply`
keeps it in sync when a different provider is selected.

It replaces the hand-written `claude-proxy.py` that used to serve Desktop alone. The config lives in `configs/litellm/config.yaml`; adding a provider is one `model_list` entry plus one key read in `configs/litellm/run-proxy.sh`.

Requests must carry the local master key `~/.config/secrets/litellm.key`, which the installer generates on first run. That key is the proxy's own password; the upstream provider keys stay in their own files and are never the proxy credential. On a new machine, after applying links and adding the Token Harbor and 100MilionSeek keys:

```bash
bash bootstrap.sh   # choose 7 for the LiteLLM proxy
# or directly: scripts/install-litellm-proxy
```

The installer generates the key if needed, removes the retired `tokenharbor-claude-proxy.service` and its files, points Claude Desktop's `inferenceCredentialHelper` at `~/.config/litellm/key-helper.sh` and its `inferenceModels` at `claude-100milionseek` (backing the 3P config up first, and changing no other field), enables and restarts the unit, tries `loginctl enable-linger` so it starts at boot without a login, then waits for `/health/liveliness` and makes one authenticated model call. If linger is refused by polkit, the service still starts after login; the installer prints a warning instead of failing. A full `bash bootstrap.sh` runs the same step. `--dry-run` and `--no-linger` are available.

Claude Code reaches it through the `milionseek-claude` command, which writes `apiKeyHelper` and `ANTHROPIC_BASE_URL` into `~/.claude/settings.json`. Run it once on a new machine, after `bootstrap.sh` with the services choice (7):

```bash
milionseek-claude      # then start a new claude session
```

That command needs `litellm.key`, which the installer generates, so run it after the installer, not before. Check the proxy with:

```bash
systemctl --user status litellm-proxy.service
journalctl --user -u litellm-proxy.service -f
curl -s http://127.0.0.1:8787/health/liveliness
```

LiteLLM starts in roughly 13–20 seconds. The launcher needs `milionseek.key` and exits with the file name if it is missing or empty, so without the 100MilionSeek key nothing answers on the port. The installer checks that key before enabling, prints a `[warn]` that names the empty file and leaves the unit disabled instead of starting a crash loop; add the key and rerun `bootstrap.sh` and it starts. `tokenharbor.key` and `brave.key` are optional: without `tokenharbor.key` the `claude-sonnet-5` model fails while `claude-100milionseek` still answers (a VM that only has the 100MilionSeek key works this way), and without `brave.key` only web search interception is unavailable. Desktop's third-party inference settings and official account login are managed separately. See the [Token Harbor notes](../../configs/tokenharbor/README.md) for the Desktop profile details; those notes include historical machine-specific state, so verify it against your installation.
