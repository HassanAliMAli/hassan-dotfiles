# Token Harbor — default setup

Token Harbor is the default gateway for the installed AI coding CLIs on this
machine (Claude Code, Codex, Qwen Code, Command Code, OpenCode, and MiMo Code).
The `th-*` wrappers remain available for isolated side-by-side profiles.
Gemini CLI cannot use Token Harbor (see below).

## 1. Add your key

The key goes in exactly one place: `~/.config/secrets/tokenharbor.key`. The file
already exists with mode `600`; put your Token Harbor API key in it:

```sh
nano ~/.config/secrets/tokenharbor.key
```

If the file does not exist yet:

```sh
chmod 700 ~/.config/secrets
install -m 600 /dev/null ~/.config/secrets/tokenharbor.key
nano ~/.config/secrets/tokenharbor.key
```

Do not run `install` again after adding the key; it truncates the file.

The key is only referenced via `TOKENHARBOR_API_KEY`, `apiKeyHelper`, Codex
`auth.command`, Command Code `!command`, `{file:...}` placeholders, and the
LiteLLM proxy (see the repo README); the key itself is never written into an
agent config. The `th-*` wrappers read the key file directly, so you can also skip
loading it into the shell.

## 2. Load the environment (optional)

New terminals load it automatically (bash, zsh, Nushell; fish is not installed).
For the current shell:

```sh
. ~/.config/tokenharbor/env.sh
```

The wrappers work without this step because each one reads the key file itself.

## 3. Use

| Command | What it does |
|---|---|
| `th-claude` | Claude Code with the Token Harbor profile (Anthropic API) |
| `th-codex` | Codex CLI with the `tokenharbor` profile (Responses API) |
| `th-opencode` | OpenCode with a private server and the Token Harbor provider; then `/models` |
| `th-qwen` | Qwen Code with an isolated Token Harbor profile (`QWEN_HOME`); then `/model` |
| `th-commandcode` | Command Code with Token Harbor BYOK in local-only mode; then `/model` |
| `mimo` | MiMo Code with Token Harbor as the default provider; then `/models` |

Plain `claude`, `codex`, `qwen`, `commandcode`, `opencode`, and `mimo` now use
the Token Harbor settings written to their normal config files.

OpenCode note: `th-opencode` passes `--standalone`, so it does not depend on the
shared background service having the key. Plain `opencode` reads the key
directly from the protected file through a `{file:...}` placeholder in
`~/.config/opencode/opencode.json`, so it no longer depends on the server's
environment.

MiMo Code note: `~/.config/mimocode/mimocode.json` defines the `tokenharbor`
provider with a `{file:...}` key reference and sets
`deepseek-v4.1-flash:free` as the default model. No environment variable or
wrapper is needed.

Codex note: `~/.codex/config.toml` and the `tokenharbor` profile use
`[model_providers.tokenharbor.auth]` with `key-helper.sh`, so plain `codex` and
`th-codex` do not depend on an exported key.

Qwen note: `th-qwen` sets `QWEN_HOME=~/.config/tokenharbor/qwen`, so its
settings and sessions are separate. Plain `qwen` keeps its original `~/.qwen`
profile and reads `TOKENHARBOR_API_KEY` from the environment; the login shell
files now set it, and `th-qwen` sets it explicitly.

Command Code note: `~/.commandcode/config.json` sets `localOnly: true` and the
default model to Token Harbor; `providers.json` reads the key through
`!key-helper.sh`. Both plain `commandcode` and `th-commandcode` therefore go
straight to Token Harbor and never to Command Code's backend. The Command Code
account login is expired, but it is not used for this model.

## 4. Verify

Configuration checks run on 2026-12-02:

- `opencode debug config` resolved `tokenharbor/deepseek-v4.1-flash:free`; the
  provider uses the documented `{file:...}` key form and reports a masked
  `apiKey`.
- `mimo debug config` resolved the `tokenharbor` provider and a non-empty key.
- `bash -lc`, `zsh -lc`, and `nu -l` each exposed `TOKENHARBOR_API_KEY` and
  `TOKENHARBOR_MODEL`.
- JSON/TOML syntax checks passed for the edited configs.
- Command Code `config get model` returned
  `tokenharbor/deepseek-v4.1-flash:free`; its `providers.json` parsed.
- The Codex binary exposes the `auth.command`, `timeout_ms`, and
  `refresh_interval_ms` fields used by the provider config.

No inference or prompt request was sent in this session, so end-to-end answers
remain unverified.

To verify later (these commands do send requests), check the key and gateway:

```sh
curl -fsS https://tokenharbor.ai/v1/models \
  -H "Authorization: Bearer $(cat ~/.config/secrets/tokenharbor.key)" | head
```

Then one tiny prompt per agent (each should answer `OK`):

```sh
th-claude -p "Reply with OK"
th-codex exec --skip-git-repo-check --sandbox read-only "Reply with OK"
th-opencode run -m tokenharbor/deepseek-v4.1-flash:free "Reply with OK"
th-qwen -p "Reply with OK"
th-commandcode -p "Reply with OK" --model tokenharbor/deepseek-v4.1-flash:free
mimo run "Reply with OK"
```

## 5. Claude Desktop (3P mode + local LiteLLM proxy)

Claude Desktop's third-party (3P) mode validates `inferenceModels` and drops any
model ID that does not look like an Anthropic model, so
`deepseek-v4.1-flash:free` cannot be selected directly. The loopback LiteLLM
proxy (see the [LiteLLM reference](../../docs/reference/litellm.md)) maps the
Anthropic-looking alias `claude-sonnet-5` to the free Token Harbor model.

The proxy is installed as the user service `litellm-proxy.service` and listens
on `127.0.0.1:8787`. It reads the upstream key from
`~/.config/secrets/tokenharbor.key`, plus its own local master key
`~/.config/secrets/litellm.key`, and never stores either key in the desktop
config.

From the repository, install and start it without manual `systemctl` commands:

```sh
bash bootstrap.sh   # choose 7 for the LiteLLM proxy
# or directly:
scripts/install-litellm-proxy
```

The installer generates the local key if needed, enables and restarts the unit,
tries `loginctl enable-linger` so it starts at boot without a login, and checks
`/health/liveliness`. If linger is refused by polkit, it prints a warning and
the service starts after login instead. A full `bash bootstrap.sh` runs the same
step. `--dry-run` and `--no-linger` are available on the installer.

1. Run `claude-desktop` and do not sign in.
2. Open `Help -> Troubleshooting -> Enable Developer Mode`.
3. Open `Developer -> Configure Third-Party Inference...`.
4. Set:
   - Inference provider: `Gateway`
   - Credential kind: `Helper script`
   - Gateway base URL: `http://127.0.0.1:8787` (no `/v1`)
   - Helper script: the absolute path printed by the installer, normally
     `/home/<you>/.config/litellm/key-helper.sh` (do not type `~/...`; Desktop
     stores the string verbatim and does not expand `~`)
   - Gateway auth scheme: `Bearer`
5. Under Models, add `claude-sonnet-5` with the label
   `DeepSeek V4.1 Flash (Free)`.
6. Click `Apply Changes`, then `Save & Restart`.

The applied configuration is also stored in
`~/.config/Claude-3p/configLibrary/9af56418-ecb9-409d-8bad-5bf996f23118.json`;
the installer points its `inferenceCredentialHelper` at
`~/.config/litellm/key-helper.sh`, backing the file up first.
Check the proxy with:

```sh
bash bootstrap.sh   # choose 7 for the LiteLLM proxy
systemctl --user status litellm-proxy.service
journalctl --user -u litellm-proxy.service -f
```

To use a paid Claude model directly instead, point the gateway base URL back at
`https://tokenharbor.ai` and use a model such as `claude-haiku-5.5`; that usage
is billed by Token Harbor.

## 6. Gemini CLI

Gemini CLI 0.70 only speaks the Gemini API, so it cannot talk to Token Harbor
directly. It stays on its Google login. Use `th-qwen` or `th-opencode` when you
want another agent on Token Harbor.

## Revert

1. Remove the `th-*` wrappers from `~/.local/bin`.
2. Remove `~/.config/tokenharbor` (this also removes the isolated Qwen profile).
3. Remove the `providers.tokenharbor` entry and the root `model` from
   `~/.config/opencode/opencode.json`.
4. Remove `~/.codex/tokenharbor.config.toml`.
5. Remove the `tokenharbor` entry from `~/.commandcode/providers.json`; delete
   the file if it becomes empty.
6. Remove `~/.config/mimocode/mimocode.json` (and the directory if empty).
7. Remove the `# >>> tokenharbor side-by-side >>>` blocks from `~/.bashrc` and
   `~/.zshrc`; remove the Token Harbor block from `~/.profile`, `~/.zshenv`,
   and `~/dotfiles/nushell/env.nu`; remove
   `~/.config/fish/conf.d/tokenharbor.fish`.
8. Remove `~/.config/secrets/tokenharbor.key` when you no longer need it.
9. Optionally remove Claude Desktop: `sudo apt remove claude-desktop`, then
   remove `/etc/apt/sources.list.d/claude-desktop.list` and
   `/usr/share/keyrings/claude-desktop-archive-keyring.asc`.
10. Disable and remove the LiteLLM proxy:
    `systemctl --user disable --now litellm-proxy.service`, then remove
    `~/.config/systemd/user/litellm-proxy.service`, `~/.config/litellm/` and
    `~/.config/secrets/litellm.key`.

The normal configs changed for Token Harbor are `~/.claude/settings.json`,
`~/.codex/config.toml`, `~/.qwen/settings.json`,
`~/.commandcode/config.json`, `~/.config/opencode/opencode.json`, and
`~/.config/mimocode/mimocode.json`. `~/.gemini/settings.json` is untouched.
