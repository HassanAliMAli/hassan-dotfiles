# What you still do by hand

> Moved from the README. The short version is in the
> [README](../../README.md#safety); this page is the full reference.
> The short list of things no script can do for you.

The bootstrap finishes without asking anything, so it also does the few things
it cannot know. This is the complete list.

**1. Your password once, for system packages.** Docker, ImageMagick, ffmpeg and
the rest come from apt. Run `bash bootstrap.sh`, choose `3`, and type your
password when asked. Without a terminal the apt rows fail individually; run
`sudo -v` first in that case.

**2. API keys you actually want to use.** Empty placeholder files already
exist, so nothing crashes; a feature simply stays off until its file has text.

```bash
ls secrets/                        # every key file; README.md explains each one
${EDITOR:-nano} secrets/brave.key  # one line, no quotes, save
bash bootstrap.sh                  # choose 5 to register MCP servers that now have a key
```

Brave Search (`brave.key`) is the one most tools use. The optional MCP keys
(Figma, Notion, Exa, Tavily, Google Analytics, Search Console, CrawlSEO) only
turn their own server on. Never commit these files — they are gitignored.

**3. Point Limelit at your site.** It ships with `example.com` so it starts
cleanly:

```bash
${EDITOR:-nano} ~/.local/share/hdf/seo-stack/limelit/limelit.yaml   # property + competitors
systemctl --user restart limelit-serve.service
```

Add the answer engines you have keys for (Claude, ChatGPT, Perplexity…) in the
`targets:` list. Alternatively `limelit login` gets a free Limelit Cloud key
instead of bringing your own provider keys.

**Limelit on 100MilionSeek, not Anthropic.** Limelit hardcodes
`api.anthropic.com` / `api.openai.com` and has no base-URL setting, so on this
machine it runs through `limelit-run`, which sets `HTTPS_PROXY` to
`limelit-llm-proxy.service` (`127.0.0.1:8899`, a mitmproxy addon in
`configs/seo/limelit-llm-route.py`). The addon rewrites the call to the LiteLLM
proxy and retargets the model to `claude-100milionseek`, so the only provider
key involved is the 100MilionSeek one already in LiteLLM. The matching target
line is:

```yaml
targets:
  - claude:anthropic:claude-100milionseek:online
```

Neither upstream serves Anthropic's server-side `web_search` tool, so the addon
runs the search itself with Brave (`secrets/brave.key`, the same key LiteLLM is
configured with) and feeds the results to the model as prompt evidence. The
citations Limelit stores are exactly that result set — real pages handed to the
model — not Anthropic-native citations. With no Brave key the run still answers,
just with no citations and a warning in `journalctl --user -u limelit-llm-proxy`.
Never call `limelit` directly for a run or MCP: use `limelit-run`, or the MCP
registration in `manifest/claude-mcp.tsv` (already `limelit-run`), so the
proxy is in the path.

**4. Sign in to your agents.** `claude` and `opencode` each ask once. If you use
a provider profile instead, run e.g. `litellm-claude` and then `claude`; see
[Provider switching](#provider-switching).

**5. Docker, if you want the twelve SEO platforms.** It is an apt row: choose
`3` in the menu. Then once, so your own user may talk to the Docker socket
without `sudo`:

```bash
sudo usermod -aG docker "$USER"     # log out and back in for it to take effect
scripts/install-seo-stack --up <app>
```

Until that one-time step the first `--up` stops with a permission error from
Docker.

**6. The Oracle VM.** `bash bootstrap.sh` → choose `8` writes
`~/.config/hdf/oracle.conf` and checks the connection. An unreachable VM never
fails the bootstrap, so this is safe on a laptop that is not on the tailnet.

**7. Optional extras that are deliberately not automatic:** Ollama (local
models), Blender and paid SEO data (DataForSEO, Ahrefs, Semrush) have no row
in the bootstrap; the free alternatives and the exact install line for each are
in [MCP-MISSING.md](../../configs/knowledge/MCP-MISSING.md).
