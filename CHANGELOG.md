# Changelog

All notable changes to this project go here. The format is
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); this project uses
semantic-ish versions: a tag marks a point that was installed and previewed on a
real machine.

## [Unreleased]

Nothing yet.

## [1.0.0] — 2026-12-22

First tagged release. Everything a new machine needs in one place.

### Added

- `bootstrap.sh` — manifest-driven setup with a menu and a preview that writes
  nothing.
- `bin/hdf-installer` — graphical picker, one row per item, nothing
  pre-selected; `bin/hdf` — the terminal menu; `bin/hdf-install-run` — the single
  code path both front ends use.
- **Uninstall** in all three entry points: select rows and remove them; never
  touches keys in `secrets/`, backups, Docker volumes/containers/images, or the
  checkout.
- Manifests for packages, file links, skills, MCP servers, optional MCP servers,
  shims, secrets, the SEO stack, content integrity, the Oracle VM and removal.
- Services: LiteLLM proxy on `127.0.0.1:8787`, Canonry, Limelit (and its routing
  proxy), OpenSERP, the content-integrity apps, and twelve Docker SEO platforms
  prepared on demand.
- The agent knowledge pack, provider switching commands, and 349 skills fetched
  from 37 upstream repositories at install time.
- `scripts/readme-check` — compares the README's numbers table with the manifest
  row counts (exit 0 / 1 / 2).
- `scripts/readme-media` — cuts the README hero GIF and poster from the tutorial
  video with ffmpeg, and reports every asset with `--check`.
- `docs/reference/` — the long-form reference (12 pages), each with a back-link.
- `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, issue templates, a pull
  request template and a CI workflow (`.github/workflows/checks.yml`).

### Changed

- `README.md` rewritten from 1040 to 189 lines: hero GIF, clone snippet, a
  checked numbers table, real captures of the installer, the `hdf` menu and a
  dry run, the safety rules, the inventory, and a reference index.
- `bin/hdf` now exports `NEWT_COLORS` for the whiptail menu: black background,
  lime selection, yellow frame. An existing `NEWT_COLORS` is left alone.
- `configs/tokenharbor/README.md` links to `docs/reference/litellm.md`.

### Fixed

- `bin/hdf-installer` printed the row object instead of the state in the status
  column.
- `bin/hdf-installer` let a long detail label push the right-packed status text
  off the right edge; the canvas now keeps the inner frame at its own width.
- The preview no longer fails on a machine without user systemd, Docker or the
  `claude` CLI: those steps report what a real run would do and exit 0, while a
  real run still stops when a real dependency is missing.

[Unreleased]: https://github.com/HassanAliMAli/hassan-dotfiles/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/HassanAliMAli/hassan-dotfiles/releases/tag/v1.0.0
