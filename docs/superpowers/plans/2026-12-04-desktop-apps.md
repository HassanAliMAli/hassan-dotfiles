# Desktop applications on a new Ubuntu system

Date: 2026-12-04
Status: Plan; no installation changes implemented.
Target: Ubuntu 26.04 desktop, existing bootstrap and hdf interface.

## Requirements

- Offer VS Code, Google Chrome, Brave, Cloudflare 1.1.1.1/WARP, CopyQ, Emote, ksnip, htop, ZapZap, Claude Desktop, ChatGPT Desktop, Obsidian and MetaTrader.
- Preserve installed software, user data, browser profiles, vaults, Wine prefixes, logins, the Claude Desktop proxy and provider settings. Do not enable network tunnels or log into accounts automatically.
- Package detection must match the actual installation method; don't install duplicates just because an executable is not on PATH. Support preview, missing-only installs, individual selection, clear failures and repeat runs.
- Keep the existing command-line bootstrap behavior compatible. Make desktop apps a separately selectable group in hdf and a CLI option; no bulk installation on headless machines without explicit selection. Explain privileges and update paths.

## Proposed sources and installation methods

| App | Plan | Source / conditions |
| --- | --- | --- |
| VS Code | Microsoft signed APT repository, stable `code` | https://code.visualstudio.com/docs/setup/linux |
| Chrome | Official Google Debian package and its documented update mechanism; check architecture and avoid overwriting an existing repository | https://support.google.com/chrome/answer/95346 |
| Brave | Brave signed APT repository, `brave-browser` | https://brave.com/linux/ |
| Cloudflare WARP (1.1.1.1) | Cloudflare signed repository, `cloudflare-warp`; install without enrolling or connecting | https://developers.cloudflare.com/warp-client/get-started/linux/ and https://developers.cloudflare.com/cloudflare-one/team-and-resources/devices/cloudflare-one-client/download/ |
| CopyQ | Ubuntu `copyq` if available; otherwise assess upstream-supported package; verify GNOME Wayland clipboard behavior | https://github.com/hluk/CopyQ |
| Emote | Flatpak from Flathub, `com.tomjwatson.Emote` | https://github.com/tom-james-watson/Emote |
| ksnip | Ubuntu `ksnip` if available; assess upstream packages otherwise | https://github.com/ksnip/ksnip |
| htop | Ubuntu APT `htop` | https://htop.dev/ |
| ZapZap | Flatpak from Flathub, `com.rtosta.zapzap`; third-party WhatsApp Web client | https://github.com/rafatosta/zapzap |
| Claude Desktop | Anthropic's official Linux APT repository, following its current instructions; preserve existing proxy/profile | https://support.claude.com/en/articles/10065433-install-claude-desktop |
| ChatGPT Desktop | Official OpenAI Linux package for supported Ubuntu versions; confirm current official download, signing and upgrade method before implementation | https://help.openai.com/en/articles/6825453-chatgpt-release-notes |
| Obsidian | Official Linux .deb where architecture supported; determine reliable vendor-supported update method before implementing | https://obsidian.md/download |
| MetaTrader | Official MetaTrader 5 Linux/Wine route, isolated Wine prefix; installer can require interaction. Version 5 is an assumption, not verified as the user's intended version | https://www.metatrader5.com/en/terminal/help/start_advanced/install_linux |

## Implementation tasks and acceptance criteria

1. Inventory package managers, installed packages, third-party sources, architecture, graphical session, Wine prefixes and existing desktop apps without exposing account data. Do not remove or replace them.
2. Design a desktop package manifest and installer adapters for APT, vendor-signed repositories, vendor downloads, Flatpak and the interactive Wine route. Ensure trusted signing, deterministic package identity, temporary-file cleanup and explicit dependency/error handling. Confirm availability of Ubuntu 26.04 packages and vendor repositories before adding each entry. Do not silently execute unverified download scripts.
3. Add an hdf checklist and a CLI desktop-only selector, with dry-run, status, per-app install and a clear summary. Detect existing Snap, Flatpak, APT and vendor installs so they are not duplicated; avoid changing default browsers, startup or network state.
4. Ensure Flatpak/Flathub setup is explicit and idempotent. Select installed apps and update mechanisms without overriding existing source configuration. Check actual method and architecture for official ChatGPT and Claude packages.
5. Handle MetaTrader as an interactive Wine installation, do not touch pre-existing prefixes; verify MT4 versus MT5 before claiming compatibility. On unsupported platforms report the limitation rather than guessing.
6. Verify in an isolated Ubuntu 26.04 desktop VM: clean install, pre-existing apps and repos, retry, dry-run with no mutations, missing dependencies, cancelled installs, update and failure reporting. Validate desktop launchers, browser launches, CopyQ/Emote clipboard and shortcuts on Wayland/X11, WARP without connection, Claude proxy preservation and MetaTrader launch. Report interactive sign-ins as unverified until performed by the owner.
7. Document exact commands, source trust, architecture, updates and unverified cases; inspect diff and preserve existing settings.

## Constraints and open points

- Installing system packages and repositories needs sudo and network access; preview alone changes nothing.
- A .deb download alone does not guarantee an update repository. Verify Obsidian's and OpenAI's supported update paths at implementation time.
- Cloudflare consumer WARP and Cloudflare One Zero Trust are distinct modes; do not enroll or activate either automatically.
- User data such as Obsidian vaults, browser profiles, messaging sessions, clipboard history, MT credentials, trading data and secrets must never enter the repository.
- Do not claim complete fresh-system support until verified on a clean target. No installs have been tested under this plan.
