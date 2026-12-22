# Repository layout

> Moved from the README. The short version is in the
> [README](../../README.md#reference); this page is the full reference.
> What each top-level folder and manifest is for.

```text
bin/        Terminal menu
bootstrap.sh  Setup entry point
configs/    Shell, terminal, agent and provider configurations
configs/knowledge/  Design, code and launch defaults every agent reads
lib/        Bootstrap helpers
manifest/   Packages, links, shims, upstream skill repositories, research Python list and expected secret paths
providers/  Provider catalog and saved agent selections
scripts/    Provider, Codex rendering, skill fetching and MCP installation tools
docs/       Reference pages and stack notes
docs/reference/  The long-form pages the README links to
docs/assets/readme/  Images embedded in the README
secrets/    Every API key for this machine (gitignored) plus the .example templates
```

Codex's `config.toml` is rendered rather than linked because Codex can append runtime sections. A full bootstrap or `--providers` seeds a missing config but leaves an existing file alone. `python3 scripts/render-codex --force` replaces it after a backup; use that only intentionally.

Run `bash bootstrap.sh` to see the menu; the header of the file lists the environment variables scripts use. The [Openference notes](../../configs/openference/README.md), [HCN Sec notes](../../configs/hcnsec/README.md), [TokenRouter notes](../../configs/tokenrouter/README.md) and [Token Harbor notes](../../configs/tokenharbor/README.md) contain provider details; the Token Harbor notes include historical machine-specific state, so verify it against your installation.
