# Running the bootstrap

> Moved from the README. The short version is in the
> [README](../../README.md#start-here); this page is the full reference.
> The menu, the installer window, uninstall and passwordless apt.

A full run first fast-forwards the checkout to the latest `main`, then fetches
the latest third-party content: skills from their
upstream repositories, MCP servers at `latest`, the newest Claude plugins and the
newest LiteLLM release. Third-party packages are installed unpinned, so each run follows
upstream rather than freezing whatever was current when the repo was written. One tracked
exception remains: `configs/nushell/data/lazyvim-keymaps.json`, a snapshot of the LazyVim
keymap reference (see the source note in `configs/nushell/autoload/commands.nu`).

Review the [package](../../manifest/packages.tsv), [link](../../manifest/links.tsv), [upstream skill](../../manifest/skills.tsv), [shim](../../manifest/shims.tsv) and [secret](../../manifest/secrets.tsv) manifests. Then run the bootstrap and pick from its menu:

```bash
bash bootstrap.sh
```

It first prints what this machine is missing, then offers:

| Choice | Runs |
| --- | --- |
| `1` Full setup | every step below, plus the checkout fast-forward |
| `2` Links only | file symlinks, skill links, MCP shims |
| `3` Packages only | install missing tools; asks before each update |
| `4` Skills only | fetch the latest skills, then link them |
| `5` MCP registrations | Claude MCP servers, all plus key-gated |
| `6` Providers only | seed Codex config, provider commands, saved selections |
| `7` Services only | install and start the LiteLLM proxy |
| `8` Oracle VM only | write the VM config and probe reachability |
| `9` Secrets only | create key placeholders, report missing keys |
| `0` SEO stack only | start the native SEO daemons, clone and prepare the Docker SEO platforms |
| `p` Preview | dry run of the full setup, changes nothing |

Several choices can be typed at once (`2 3` applies links, then packages). There
are no command-line flags; scripts inside this repo set `HDF_STEPS` instead.

A full `bash bootstrap.sh` run (choice 1) does every step: the checkout update, package checks, secret migration, skills fetch, links, Codex config seeding, provider commands and saved provider selections, and the LiteLLM proxy service. It can offer updates; `HDF_UPDATE=0 bash bootstrap.sh` installs missing tools only. Existing link targets are backed up by default.

Nothing has to exist before the first run. Any key file missing from `secrets/` is created as an **empty placeholder** (mode 600) with its `~/.config/secrets` symlink, so every script finds its path and no step has to guess; an empty file simply means "not configured yet". Add a key later by editing that file and re-running `bash bootstrap.sh`. The one key the bootstrap writes itself is `litellm.key`.

Installation commands may require `sudo`, network access, npm or existing package sources. The bootstrap reports individual failures in its summary. Inspect the output before relying on the setup.

## Graphical installer

On Ubuntu, open the project folder and double-click **Start Setup.desktop**. It runs `bin/hdf-setup`, which opens the window when a desktop session and tkinter are available and the terminal menu (`bin/hdf`) otherwise. The window lists every installable thing on its own row — each package, each skill repository, each file-link group, each MCP server, each daemon and app — with its current state (installed, missing, no key, active). Tick only what you want and press **Install selected**; nothing is pre-selected, nothing installs in the background, and there is no "install everything" button. **Preview** runs the same selection as a dry run.

```bash
hdf-installer            # the window (also: bin/hdf-installer)
hdf-installer --check    # print every row and its state, no window
hdf-install-run --packages fd-find --links --link-filter '~/.config/hdf' --dry-run
```

The window is a front end for `bin/hdf-install-run`, the single code path: it takes one flag per group or item, runs them in a safe order, and reports per-item results in the log and in `~/.local/state/hdf/logs/`. The project folder must remain in place while it runs.

### Uninstall

The same rows can be removed: tick them and press **Uninstall selected** (the terminal menu has the same choice under **uninstall**). A confirmation lists exactly what will go before anything runs. Removal is `hdf-install-run --uninstall` with the same selection flags: packages use `manifest/remove.tsv` (run in reverse order, so tools go before the runtimes they need), file links are unlinked, skill packs lose their clone, copied folders, symlinks and runtime, app clones are stopped and deleted (hand-edited `.env` files are copied to `~/.local/share/hdf/backups/` first), and systemd units, MCP registrations and plugins are removed. Never deleted: your keys in `secrets/`, backups, Docker volumes/containers/images, and this checkout (so it can be installed again).

```bash
hdf-install-run --uninstall --packages claude,whisper --links --dry-run   # preview
hdf-install-run --uninstall --skill-repo emilkowalski/skills --plugins
```

The terminal menu asks separately before removing apt packages, because removing `whiptail` takes the menu with it.

### Sudo without a password prompt

Apt packages need root. The **Passwordless apt** row (or `hdf-install-sudoers --apply`) writes one sudoers drop-in, `/etc/sudoers.d/hdf-installer`, that allows *only* the commands `manifest/packages.tsv` runs with sudo — `apt-get update`, the listed `apt-get install -y <pkg>` rows, and the keyring `install`/`gpg`/`tee` steps for nushell, nodejs and wezterm. It is validated with `visudo` before it is moved into place, regenerated from the manifest each time, and removed with `hdf-install-sudoers --remove`. Without it, the installer asks for the password in its own dialog once per run and passes it to every `sudo` call through a temporary PATH wrapper (sudo-rs only reads the askpass helper with `-A`, and its timestamp is per-session). A wrong password is rejected and the dialog is shown again, up to three attempts; **Cancel** or three wrong attempts ends the run before anything is installed.

## Terminal menu

`bash bootstrap.sh` needs no flags and prints what the machine is missing first. You can also launch the `hdf` menu from a terminal, even before applying links:

```bash
bash bin/hdf
```

After applying links, ensure `~/.local/bin` is on your `PATH` and use:

```bash
hdf
```

The menu can preview setup, apply links, manage packages, inspect key presence, install and start the LiteLLM proxy, select and apply providers, add an API provider, regenerate provider commands, return one agent or every agent to official login, and restore supported agents to official login. It is the terminal counterpart of the graphical installer and covers the choices the window does not: provider selection, saved-provider apply, and returning agents to official login.
