# Open-source SEO stack

> Moved from the README. The short version is in the
> [README](../../README.md#what-you-get); this page is the full reference.
> The native daemons, the twelve Docker platforms, and how each one is started.

The `stack` step runs after `services` and does two things, both installed from
manifests in this repo:

1. **Native daemons** (`configs/seo/systemd/*.service`, `scripts/install-seo-services`).
   Four systemd user units listen on loopback only and start at login:
   Canonry `127.0.0.1:4100`, Limelit's routing proxy `127.0.0.1:8899`,
   Limelit `127.0.0.1:1515`, OpenSERP `127.0.0.1:7000`.
   Their config (`configs/seo/limelit.yaml`) and data directories live under
   `~/.local/share/hdf/seo-stack/`, never in the repo. The same daemons
   back the always-on MCP servers `canonry`, `openserp` and `limelit`, so once
   bootstrap finishes both Claude Code and OpenCode can search the web
   (`openserp`), check AI-search visibility (`limelit`, `canonry`) and run
   audits (`codoseo`, `seoskill`) with no further setup.
2. **Docker platforms** (`manifest/seo-stack.tsv`, `scripts/install-seo-stack`).
   Twelve open-source SEO apps are shallow-cloned to
   `~/.local/share/hdf/seo-stack/<name>/`, their `.env` files are seeded once
   from the example with the host port set, and an index is written to
   `~/.local/share/hdf/seo-stack/README.md`. Only the two main platforms
   (`openseo` on 3001, `crawlseo` on 3000) start automatically; the other ten
   are prepared on demand (`scripts/install-seo-stack --up NAME`). Without
   Docker the step prints what will be cloned and skips it cleanly; install
   `docker.io` and `docker-compose-v2` (packages step, needs sudo) and rerun.

Full description, ports, env vars and the per-tool classification are in
[docs/open-source-seo-stack.md](../../docs/open-source-seo-stack.md).

A full setup (choice 1) runs the providers step too: it regenerates the
provider commands, writes `~/.config/hdf/providers.map` (key paths, never key
values) and applies any saved selections. With no keys yet this still succeeds;
the commands simply refuse to switch until the key file is non-empty. The
LiteLLM proxy is skipped with a warning (unit disabled) until the Token Harbor
and 100MilionSeek key files are filled in, then the next run starts it.
