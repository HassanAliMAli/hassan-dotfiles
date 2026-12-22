# Hassan Dotfiles

[![License: MIT](https://img.shields.io/badge/license-MIT-E4FF3D?labelColor=0B0B0C)](LICENSE)
[![Release](https://img.shields.io/github/v/release/HassanAliMAli/hassan-dotfiles?color=E4FF3D&labelColor=0B0B0C)](https://github.com/HassanAliMAli/hassan-dotfiles/releases)

![Hassan Dotfiles — one repository for your terminal, your coding agents and your developer tools](docs/assets/readme/hero.gif)

A manifest-driven Ubuntu 26.04 setup: one repository for your terminal, your
coding agents, your developer tools and the providers behind them. Clone it,
preview what it will change, then apply it.

```bash
git clone https://github.com/HassanAliMAli/hassan-dotfiles.git
cd hassan-dotfiles
bash bootstrap.sh        # p = preview (changes nothing), 1 = full setup
```

<!-- readme-check:start -->
| What | Count |
| --- | --- |
| System packages | 60 |
| File links | 134 |
| Skill repositories | 37 |
| MCP servers | 14 |
| Optional MCP servers | 8 |
| Key files | 21 |
<!-- readme-check:end -->

Everything is declared in plain TSV manifests under [`manifest/`](manifest/).
Nothing is hidden: the preview prints every package, link and backup before
anything is written.

## Proof

**Preview first.** The dry run prints every row and the summary, and writes
nothing. Real output from a dry run on this machine:

![Dry-run output ending in 134 links ok, 0 failures](docs/assets/readme/dry-run.webp)

**One row per item in the window.** Open **Start Setup.desktop** (or run
`hdf-installer`): nothing is pre-selected, nothing runs in the background, and
every row shows its own state.

![The installer window: one row per item with its current state](docs/assets/readme/installer.webp)

**A terminal menu for the rest.** After linking, `hdf` gives you the same
choices plus provider switching and uninstall:

![The hdf menu](docs/assets/readme/menu.webp)

## Start here

You need Ubuntu 26.04, internet, and your login password for the one `sudo`
step. Nothing else has to be installed first.

**1. Clone and preview.** The menu prints what this machine is missing, then
asks what to run. Type `p` for a preview — it changes nothing.

```bash
git clone https://github.com/HassanAliMAli/hassan-dotfiles.git
cd hassan-dotfiles
bash bootstrap.sh
```

**2. Run the full setup.** Type `1`. It asks for your password once (apt
packages), then runs: checkout update → packages → secrets → skills → links →
MCP registrations → providers → LiteLLM proxy → SEO stack → Oracle VM check.
Expect 5–15 minutes the first time; most of it is downloading. Every failure is
listed again at the end — read that summary.

Two steps skip cleanly instead of failing: the LiteLLM proxy stays off until
its provider keys exist, and the Docker SEO apps wait until Docker is installed.
Both start on the next run after you add the key or the package.

**3. Open your agents.** They already have the skills, MCP servers, slash
commands and knowledge files.

```bash
claude        # Claude Code
opencode      # OpenCode
```

**4. Check the services.**

```bash
scripts/install-seo-services --status
systemctl --user list-units 'litellm*' 'canonry*' 'limelit*' 'openserp*'
```

**5. Update later:** run `bash bootstrap.sh` and choose `1` again. It
fast-forwards the repo and fetches the newest skills, MCP servers and plugins.
Nothing is pinned, so you always follow upstream.

## Safety

This setup edits your home directory, so the rules are explicit:

- **Preview before applying.** `p` in the menu, or **Preview (dry run)** in the
  window, prints every change and writes nothing.
- **Existing files are backed up** to a timestamped `.bak.<time>` beside the
  original. `--no-backup` deletes instead; use it deliberately.
- **Links point back into this repository.** Editing a linked config edits the
  repo, and moving the repo breaks the links.
- **Keys never leave your machine.** Every key lives in `secrets/` (gitignored)
  as an empty 600 placeholder until you fill it; nothing is committed.
- **Uninstall exists, and it is honest.** Tick rows and press **Uninstall
  selected**, or use `hdf` → `uninstall`. A confirmation lists exactly what
  will go. It never deletes your keys in `secrets/`, your backups, Docker
  volumes/containers/images, or this checkout.

```bash
hdf-install-run --uninstall --packages claude,whisper --links --dry-run   # preview
hdf-install-run --uninstall --skill-repo emilkowalski/skills --plugins
```

## What you get

| Area | What it brings |
| --- | --- |
| Terminal and shell | WezTerm, Nushell, Bash, Zsh, Starship and Zoxide |
| Development tools | Git, ripgrep, fd-find, bat, eza, Node.js, Python, GitHub CLI, pnpm, Wrangler and uv |
| Coding agents | Claude Code, Codex, OpenCode, Qwen Code, Command Code, MiMo Code, Gemini CLI and Antigravity CLI |
| MCP tooling | Context7, Playwright, Chrome DevTools, Serena, Brave Search, GitHub, `aegis-integrity` and `content-integrity`; key-gated rows switch on when their key exists |
| Agent skills | 349 skills fetched from 37 upstream repositories and linked into `~/.agents/skills` and `~/.claude/skills` |
| Provider profiles | One command moves an agent between providers; `default-all` returns every agent to official login |
| Content integrity | Plagiarism, AI-text and citation checks: AEGIS, Noplag, Plagcheck, Veritext and SearXNG |
| SEO stack | Native daemons (Canonry, Limelit, OpenSERP) plus twelve self-hosted Docker platforms, prepared on demand |
| Local proxy | LiteLLM on `127.0.0.1:8787`, so every agent shares one upstream key |
| Remote machine | `oracle`, one command to start, stop and inspect the VM desktop, terminal and ledger |

Every service listens on `127.0.0.1` only. The full inventory is in
[docs/reference/included.md](docs/reference/included.md).

## Installer and menu

**Start Setup.desktop** opens `bin/hdf-setup`, which shows the window when a
desktop session and tkinter are available and the terminal menu otherwise.

```bash
hdf-installer            # the window
hdf-installer --check    # print every row and its state, no window
hdf                      # the terminal menu (after links)
bash bin/hdf             # the terminal menu, before links
```

Both are front ends for `bin/hdf-install-run`, the single code path. It takes
one flag per group or item, runs them in a safe order, and reports per-item
results in the log and in `~/.local/state/hdf/logs/`. The project folder must
stay in place while it runs.

Apt packages need root. The **Passwordless apt** row writes one sudoers
drop-in that allows only the commands this repo's manifest runs; without it the
installer asks for the password in its own dialog once per run. Details:
[docs/reference/bootstrap.md](docs/reference/bootstrap.md).

## Reference

The README stays short; the full detail lives in `docs/reference/`:

| Page | What is in it |
| --- | --- |
| [Services](docs/reference/services.md) | Every service, port, unit and log command |
| [Included](docs/reference/included.md) | The full inventory: tools, skills, SEO stack, media tools |
| [Bootstrap](docs/reference/bootstrap.md) | Menu choices, installer, uninstall, sudoers drop-in |
| [By hand](docs/reference/by-hand.md) | The few steps no script can do for you |
| [Keys](docs/reference/keys.md) | Key files, placeholders and the secrets rules |
| [Skills](docs/reference/skills.md) | The 349 skills, the knowledge pack, slash commands |
| [Providers](docs/reference/providers.md) | Catalog, saved selections, switching and official login |
| [SEO stack](docs/reference/seo-stack.md) | Native daemons and the twelve Docker platforms |
| [LiteLLM](docs/reference/litellm.md) | The local proxy and its upstream keys |
| [Oracle VM](docs/reference/oracle-vm.md) | The remote desktop, terminal and ledger |
| [Troubleshooting](docs/reference/troubleshooting.md) | Common symptoms and their fix |
| [Repository](docs/reference/repository.md) | What each folder and manifest is for |

## Contributing and license

Issues and pull requests are welcome — most additions are one manifest row.
Read [CONTRIBUTING.md](CONTRIBUTING.md) first; it lists the checks CI runs and
the rules that are not negotiable (no secrets, no destructive default, no
numbers you did not count). For a security problem, use private reporting as
described in [SECURITY.md](SECURITY.md) instead of an issue.

MIT — see [LICENSE](LICENSE). Agent skills are third-party work fetched at
install time from each author's repository and keep their own licenses.
This is a personal setup shared in the open: read the manifests, preview the
changes, and adapt what you need.
