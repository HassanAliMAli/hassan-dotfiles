# Hassan Dotfiles

A personal, manifest-driven setup for an Ubuntu development machine. It brings together shell and terminal configuration, developer tools, coding agents, and provider switching in one repository.

> Designed for Ubuntu 26.04. Review the manifests and preview changes before applying them: managed configuration files are linked into your home directory, so edits to those links also edit this repository.

## What is included

| Area | Configuration and tools |
| --- | --- |
| Terminal and shell | WezTerm, Nushell, Bash, Zsh, Starship and Zoxide |
| Development tools | Git, ripgrep, fd-find, bat, eza, Node.js, Python, GitHub CLI, pnpm, Wrangler and uv |
| Coding agents | Claude Code, Codex, OpenCode, Qwen Code, Command Code, MiMo Code, Gemini CLI and Antigravity CLI |
| Provider profiles | Token Harbor, Openference, OpenRouter, HCN Sec and TokenRouter, plus commands to return supported agents to official login |
| MCP tooling | Context7, Playwright, Chrome DevTools, Serena, Brave Search and GitHub MCP servers |
| Interface | `hdf`, an interactive terminal menu for common setup and provider operations |

The full package list and installation commands are in [manifest/packages.tsv](manifest/packages.tsv). Availability depends on the machine, package sources and upstream installers. Desktop apps such as VS Code, Chrome, CopyQ and ksnip are **planned, not currently installed by this project**; see the [desktop apps plan](docs/superpowers/plans/2026-12-04-desktop-apps.md).

## Getting started

Clone the repository and preview the setup:

```bash
git clone https://github.com/HassanAliMAli/hassan-dotfiles.git
cd hassan-dotfiles
bash bootstrap.sh --dry-run --no-update
```

Review [package](manifest/packages.tsv), [link](manifest/links.tsv), [shim](manifest/shims.tsv) and [secret](manifest/secrets.tsv) manifests. Then choose the steps you need:

```bash
# Install missing packages without updating installed ones
bash bootstrap.sh --packages --no-update

# Apply configuration links and available MCP shims
bash bootstrap.sh --links

# Install, enable and health-check the Claude Desktop proxy
bash bootstrap.sh --services
```

A full `bash bootstrap.sh` runs the default setup, including package checks, secret checks, links, Codex config seeding and the Claude Desktop proxy service. It can offer updates; use `--no-update` to install missing tools only. Provider selections are applied separately. Existing link targets are backed up by default; `--no-backup` removes them instead, so use it only deliberately.

Installation commands may require `sudo`, network access, npm or existing package sources. The bootstrap reports individual failures in its summary. Inspect the output before relying on the setup.

### Terminal menu

On Ubuntu, open the project folder and double-click **Start Setup.desktop**. If your file manager asks, allow it to launch; some desktops require you to mark the launcher as trusted first. The project folder must remain in place while setup runs. A terminal opens and offers to install `whiptail` using `sudo` if it is missing. Internet access and an administrator password may be required.

Choose **Run complete setup** in the menu to install missing tools and apply the configuration. You can also launch the same menu from a terminal, even before applying links:

```bash
bash bin/hdf
```

After applying links, ensure `~/.local/bin` is on your `PATH` and use:

```bash
hdf
```

The menu can preview setup, apply links, manage packages, inspect key presence, install and start the Claude Desktop proxy, select and apply providers, and restore supported agents to official login. It is a terminal interface, not a graphical desktop app.

## API keys

Create only the keys you need in `~/.config/secrets/`, with a private directory and files. For example, create an OpenRouter key file **only if it does not already exist**:

```bash
mkdir -p ~/.config/secrets
chmod 700 ~/.config/secrets
(umask 077; touch ~/.config/secrets/openrouter.key)
chmod 600 ~/.config/secrets/openrouter.key
$EDITOR ~/.config/secrets/openrouter.key
```

Use `openference.key`, `tokenharbor.key`, `codecraf.key` (HCN Sec), and `tokenrouter.key` for the other providers. Put the key in its file; do not commit it or paste it into commands or logs. See [manifest/secrets.tsv](manifest/secrets.tsv) for other expected keys. Provider pricing, model availability and account eligibility can change. Openference may require an eligible plan or credit balance even for a model labelled free.

## Provider switching

After linking and adding the relevant key, switch the persistent settings used by new sessions:

```bash
openference-claude
# or: openrouter-claude / tokenharbor-claude / hcnsec-claude / tokenrouter-claude
claude

openrouter-codex
# or: tokenrouter-claude / tokenrouter-codex / tokenrouter-opencode
codex
```

The same `<provider>-<agent>` pattern is available for `claude`, `opencode`, `mimo` and `commandcode` with every provider, and for `codex` with `openference`, `openrouter`, `tokenharbor` and `tokenrouter`. HCN Sec's `hcnsec-codex` is the profile wrapper shown below. HCN Sec reads `codecraf.key`; the other providers use `<provider>.key`. TokenRouter defaults to `anthropic/claude-sonnet-4.6` for Claude Code and `deepseek/deepseek-v4.1-flash-1017-free` for other agents. The Claude model requires account access; it was not listed by the checked account. Model availability and charges depend on your account. Qwen also requires `TOKENROUTER_API_KEY` in its environment. For Codex and other agents, validate compatibility and account access before relying on the selected model. These commands change live user settings, preserve unrelated settings and make private backups. Restart an existing session to pick up changes. `openai-codex` selects the built-in OpenAI provider; it still requires OpenAI authentication.

Codex also has one-shot profile wrappers that do not change the base `~/.codex/config.toml`:

```bash
or-codex       # OpenRouter profile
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
# or: or-opencode / th-opencode
```

Run `/models` in OpenCode to choose a model; use `/connect` to add a provider when needed. The launch-specific wrappers are distinct from the persistent `openference-opencode` and `openrouter-opencode` switch commands.

The tracked defaults currently name `DeepSeek-V4.1-Flash-1017-Free` for Openference, `recursive/flint-v1.1:free` for OpenRouter, `deepseek-v4.1-flash:free` for Token Harbor, `DeepSeek-V4.1-Flash` for HCN Sec and `deepseek/deepseek-v4.1-flash-1017-free` for TokenRouter. Confirm the model and account access with the provider before use. Provider settings and agent compatibility have **not** been verified by a successful live inference request.

### Saved provider selections

For repeatable setup, manage the registry separately:

```bash
python3 scripts/providers list
python3 scripts/providers set claude openference
python3 scripts/providers apply --dry-run
python3 scripts/providers apply

# Predefine every catalog provider for the multi-provider agents
python3 scripts/providers attach --dry-run
python3 scripts/providers attach
```

`attach` defines providers for Codex, Qwen, MiMo and Command Code without changing their active model; name `opencode` explicitly (`--agents codex,opencode`) to include it. `add-all` remains available as a deprecated alias. The registry supports Claude Code, Codex, OpenCode, Qwen, MiMo and Command Code; `none` leaves an agent unchanged. Direct switch commands do not update registry selections. `bash bootstrap.sh --providers` regenerates provider commands, defines every catalog provider for the default agents, then applies the saved selections. Qwen reads its selected key from the named environment variable, such as `OPENFERENCE_API_KEY`. Gemini is not provider-switched by this registry.

## Return to official login

```bash
official-all             # clear known third-party defaults for supported agents
# or reset just one:
official-agent claude
```

Single-agent options include `claude`, `codex`, `opencode`, `qwen`, `commandcode`, `mimo` and `gemini`; Gemini is inspected but left unchanged. The reset backs up changed files and preserves keys, credentials, sessions, custom provider definitions and unrelated settings. Review its output, restart the agent and complete its official sign-in flow. For OpenCode use `/connect` and `/models`; for Qwen use `/auth`.

Environment variables or project and managed settings can still override global settings. The reset reports relevant environment variable names; start a clean terminal or unset overrides as needed. Claude Desktop has separate settings and is not reset by these commands.

## Claude Desktop proxy

The Token Harbor Claude Desktop profile uses a separate loopback alias proxy. On a new machine, after applying links and adding the Token Harbor key, install and start its user service:

```bash
bash bootstrap.sh --services
# or directly: scripts/install-claude-proxy
```

The installer runs `daemon-reload`, enables and restarts the unit, tries to enable systemd linger so it starts at boot without a login, and checks `http://127.0.0.1:8787/health`. If linger is refused by polkit, the service still starts after login; the installer prints a warning instead of failing. A full `bash bootstrap.sh` runs the same step. Check the unit with:

```bash
systemctl --user status tokenharbor-claude-proxy.service
journalctl --user -u tokenharbor-claude-proxy.service -f
```

This service supports the existing Token Harbor Desktop profile; it is not a general provider proxy. Desktop's third-party inference settings and official account login are managed separately. See the [Token Harbor notes](configs/tokenharbor/README.md) for profile details; those notes include historical machine-specific state, so verify it against your installation.

## Repository layout

```text
bin/        Terminal menu
bootstrap.sh  Setup entry point
configs/    Shell, terminal, agent and provider configurations
lib/        Bootstrap helpers
manifest/   Packages, links, shims and expected secret paths
providers/  Provider catalog and saved agent selections
scripts/    Provider, Codex rendering and MCP installation tools
docs/       Design documents and implementation plans
secrets/    Secret-handling guidance; keep actual keys outside the repository
```

Codex's `config.toml` is rendered rather than linked because Codex can append runtime sections. A full bootstrap or `--providers` seeds a missing config but leaves an existing file alone. `python3 scripts/render-codex --force` replaces it after a backup; use that only intentionally.

Run `bash bootstrap.sh --help` for the complete option list. The [Openference notes](configs/openference/README.md), [HCN Sec notes](configs/hcnsec/README.md), [TokenRouter notes](configs/tokenrouter/README.md) and [Token Harbor notes](configs/tokenharbor/README.md) contain provider details; the Token Harbor notes include historical machine-specific state, so verify it against your installation.
