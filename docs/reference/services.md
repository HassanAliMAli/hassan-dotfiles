# What runs on this machine

> Moved from the README. The short version is in the
> [README](../../README.md#what-you-get); this page is the full reference.
> Every service, its port, and how to start, stop and read its logs.

Everything below listens on `127.0.0.1` only — reachable from this computer,
not from your network. There is no public URL and no port forwarding.

## Always on (systemd user units, start at boot)

These five are enabled, so they come back after a reboot without you logging in
(lingering is on). All commands are `systemctl --user …`.

| Service | Unit | Address | What it is |
| --- | --- | --- | --- |
| LiteLLM proxy | `litellm-proxy.service` | http://127.0.0.1:8787 | One local proxy in front of Token Harbor and 100MilionSeek for Claude Desktop and Claude Code |
| Canonry | `canonry-serve.service` | http://127.0.0.1:4100 | AEO/GEO dashboard + API + `canonry` MCP. Health: http://127.0.0.1:4100/health |
| Limelit routing proxy | `limelit-llm-proxy.service` | http://127.0.0.1:8899 | mitmproxy addon behind Limelit: rewrites its hardcoded Anthropic/OpenAI calls to LiteLLM and runs the Brave search for its `web_search` tool |
| Limelit | `limelit-serve.service` | http://127.0.0.1:1515 | AI-search visibility dashboard. First open redirects to `/setup`. Runs through `limelit-run`, so it requires the routing proxy |
| OpenSERP | `openserp-serve.service` | http://127.0.0.1:7000 | Self-hosted SERP API (no web page; it answers `/google/search?text=…` and similar) |

**Everyday commands** (swap in any unit name above):

```bash
systemctl --user status litellm-proxy.service     # is it running? why not?
systemctl --user restart canonry-serve.service    # apply a config change
systemctl --user stop limelit-serve.service       # stop until next boot/login
systemctl --user start limelit-serve.service      # start it again
systemctl --user disable --now openserp-serve.service   # stop AND keep it off after reboot
systemctl --user enable --now openserp-serve.service    # turn it back on for good
journalctl --user -u limelit-serve.service -f     # follow the logs (Ctrl+C to leave)
journalctl --user -u canonry-serve.service -n 50  # last 50 lines
```

Stop or start all five at once:

```bash
systemctl --user stop litellm-proxy.service canonry-serve.service limelit-llm-proxy.service limelit-serve.service openserp-serve.service
systemctl --user start litellm-proxy.service canonry-serve.service limelit-llm-proxy.service limelit-serve.service openserp-serve.service
```

Quick health check without any tooling:

```bash
curl -s http://127.0.0.1:8787/health/liveliness   # LiteLLM  -> "I'm alive!"
curl -s http://127.0.0.1:4100/health              # Canonry  -> {"status":"ok",...}
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:1515/   # Limelit -> 303 (redirect to /setup)
curl -s -o /dev/null -w '%{http_code}\n' 'http://127.0.0.1:7000/google/search?text=hello'   # OpenSERP
ss -lnt 'sport = :8899'            # Limelit routing proxy listening (no HTTP page)
```

For OpenSERP any answer that comes back at all means the daemon is up: `200`
with results, or `403`/`429` when the search engine rate-limits or blocks a
scrape. It fetches public search pages, so that happens and is upstream
behaviour, not a broken install — try again later or another engine
(`/bing/search`, `/duckduckgo/search`, `/yandex/search`).

## MCP servers (no port, nothing to start)

The MCP servers (`brave-search`, `playwright`, `context7`, `canonry`,
`codoseo`, `openserp`, `limelit`, `seoskill`, `aegis-integrity`,
`content-integrity`, …) are not daemons. The agent starts each one when it
needs it and stops it after. To check them:

```bash
claude mcp list        # every server and whether it connects
```

`aegis-integrity` and `content-integrity` are the editorial gate: plagiarism,
citation and AI-text checks. The checks run locally; AI-text judgement and
every explanation go to **100MilionSeek** through the same local proxy Claude
Code and Desktop use, so no model runs on this laptop's CPU. See
[Content integrity](#content-integrity).

## Content integrity apps (on demand)

Four plagiarism / AI-text engines are cloned into
`~/.local/share/hdf/content-integrity/`: Noplag (corpus matching), Plagcheck
(web-sourced), Veritext (verbatim + AI signals, no Docker needed) and SearXNG
(Plagcheck's search backend). Three need Docker, so without it they sit cloned
and seeded until the first `--up`. AEGIS needs neither Docker nor a key and is
always available.

```bash
scripts/install-content-integrity --status      # cloned? .env? running? port?
scripts/install-content-integrity --up veritext # the one that runs natively, torch-free
aegis report draft.md                           # plagiarism + citations + AI signals
```

Only Plagcheck needs a local model; Noplag, SearXNG, AEGIS, Veritext and the
`content-integrity` MCP itself run without one. `veritext-lite` keeps the
~2.5 GB torch download out.

The AI-text judgment, the report explanation and any editorial question go to
100MilionSeek from the `content-integrity` MCP (`check_ai_text`,
`ask_100milionseek`). Full detail, including what each engine can and cannot
see: [docs/content-integrity.md](../../docs/content-integrity.md).

## Docker SEO platforms (on demand)

Twelve self-hosted SEO apps are cloned into `~/.local/share/hdf/seo-stack/` by
the SEO stack step. They need Docker, which the packages step installs (apt,
your password once). Until Docker is installed that folder holds only Limelit's
config and OpenSERP's data, and every command below says so instead of failing.
After installing Docker, run `sudo usermod -aG docker "$USER"` once and log out
and back in, or `docker compose` refuses the socket as your user.

| App | Address | Starts on its own? |
| --- | --- | --- |
| OpenSEO | http://127.0.0.1:3001 | yes |
| CrawlSEO | http://127.0.0.1:3000 | yes |
| RankMeFast | http://127.0.0.1:43000 | no |
| Bisibility | http://127.0.0.1:3030 | no |
| All-In-One SEO | http://127.0.0.1:3040 | no |
| SerpBear | http://127.0.0.1:3010 | no |
| OpenGSC | http://127.0.0.1:3020 | no |
| SEOnaut | http://127.0.0.1:9000 | no |
| DispatchSEO | http://127.0.0.1:4005 | no |
| GetCito | fixed ports 3000 and 80 — only when those are free | no |
| KeywordPro | starts Postgres 5434 + Redis 6381 only; run the app with `pnpm dev` | no |
| Elmo | interactive: `npx -y @elmohq/cli init`, then `elmo compose up -d` | no |

```bash
scripts/install-seo-stack --status          # cloned? .env? running? port?
scripts/install-seo-stack --up serpbear     # start one (downloads images the first time)
scripts/install-seo-stack --down serpbear   # stop one; its data and .env stay
scripts/install-seo-stack --stop            # stop every Docker app
scripts/install-seo-stack --dry-run         # show what a run would do
```

Only OpenSEO and CrawlSEO start automatically, because ten Next.js dashboards
running at once is not what a laptop wants. Each app's `.env` is seeded once
with the right host port; edit it in place in
`~/.local/share/hdf/seo-stack/<app>/` if an app asks for a key.

## The Oracle VM (a different machine)

These are not local ports; `oracle` drives the remote VM over SSH/Tailscale.

```bash
oracle status                  # every unit and session
oracle open desktop            # start the GUI desktop and MT5
oracle close desktop           # stop it
oracle open all                # desktop + terminal + ledger
oracle close all               # stop everything in this setup
```

When `desktop` is open, the VM's noVNC page is at
`http://<vm-tailnet-ip>:6080/vnc.html` and the Market Ledger at
`http://<vm-tailnet-ip>:8000`. See [Oracle VM control](#oracle-vm-control).

## Where things live

| Path | What is in it |
| --- | --- |
| `~/.local/share/hdf/seo-stack/` | Limelit config and data now; after a run with Docker, the app clones and a generated index `README.md` |
| `~/.local/share/hdf/content-integrity/` | the four content-integrity clones, their seeded `.env` files and a generated index `README.md` |
| `~/.local/share/hdf/content-integrity-venv` | Python runtime for the `content-integrity` MCP server (mcp 2.x) |
| `~/.local/share/hdf/ai-detectors-venv` | only with `--with-local-models`: CPU torch + transformers for the opt-in Desklib/Vanguard classifiers |
| `~/.canonry/` | Canonry's `config.yaml`, `data.db` and generated API key |
| `~/.local/share/claude-seo/.venv` | Python runtime for the claude-seo skill pack |
| `~/.local/share/hdf/research-venv` | research Python libraries |
| `~/.claude/skills/`, `~/.agents/skills/` | the linked skills (same files, two paths) |
| `~/.config/hdf/knowledge/` | the knowledge pack every agent reads |
| `secrets/` (in the repo) | your key files, gitignored, symlinked to `~/.config/secrets/` |
