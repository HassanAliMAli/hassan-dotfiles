# Content integrity — plagiarism, AI-text and citation checks, locally

A free editorial gate that runs its checks on this machine and sends every
**AI-text judgement and explanation** to 100MilionSeek. No LLM or classifier
weights are loaded on your laptop: the model runs on the API, your CPU does
not.

Nothing here is Copyleaks or Turnitin, and none of it sees the whole web:
each engine sees only the corpus you give it, the search results it can fetch,
or the text you paste. That limit is the honest part of this page — read the
[What each engine can and cannot see](#what-each-engine-can-and-cannot-see)
table before trusting a number.

Two pieces are always installed, because they need no key of their own and no
Docker:

| Piece | What it does | How it is reached |
| --- | --- | --- |
| **AEGIS Integrity** | n-gram + semantic plagiarism, citation and quotation issues, stylometry, AI-text signals, self-plagiarism against a local index | `aegis` CLI, `aegis-mcp` MCP server |
| **Content Integrity MCP** | One server that calls AEGIS, the self-hosted apps, and **100MilionSeek** for the AI-text judgment and the explanation | `content-integrity-mcp` MCP server |

Four apps are cloned and ready but **not started**: three need Docker, the
fourth starts on demand. They add corpus matching, web-sourced plagiarism and
sealed reports:

| App | Address | License | Started by |
| --- | --- | --- | --- |
| Noplag Engine | http://127.0.0.1:8100 | Apache-2.0 | `scripts/install-content-integrity --up noplag` (Docker) |
| Plagcheck | http://127.0.0.1:8000 (API), :8501 (UI) | MIT | `--up plagcheck` (Docker) |
| Veritext | http://127.0.0.1:8300 (API) | MIT | `--up veritext` (native, no Docker, torch-free) |
| SearXNG | http://127.0.0.1:8180 | AGPL-3.0 | `--up searxng` (Docker) — Plagcheck's search backend |

AEGIS is AGPL-3.0. Both MCP servers are local stdio servers: no port, nothing
running in the background, the agent starts them when a check is asked for.

## Everyday commands

```bash
scripts/install-content-integrity --status       # cloned? .env? running? port?
scripts/install-content-integrity --up veritext  # start one (Veritext needs no Docker)
scripts/install-content-integrity --up noplag    # Docker apps: images download the first time
scripts/install-content-integrity --down noplag  # stop one; data and .env stay
scripts/install-content-integrity --dry-run      # show what a run would do
```

The clones live in `~/.local/share/hdf/content-integrity/<app>/`, separate
from the SEO stack. Each `.env` was seeded from the project's example (SearXNG
got a generated `SEARXNG_SECRET`); edit it in place, it is never committed.
Plagcheck is pointed at the local SearXNG through
`PLAGCHECK_SEARCH_BACKEND=searxng` and `PLAGCHECK_SEARXNG_URL`, so it does not
depend on the `ddgs` rate limit.

Without Docker the command still clones and seeds; it only skips the start
half, so everything is ready for the first `--up` after Docker is installed.

### Which of these need a local model

Only **Plagcheck** does. Its pipeline builds a bi-encoder and a cross-encoder
in-process, and its Dockerfile pre-downloads both at build time. There is no
way to point it at an API: 100MilionSeek exposes chat models only
(`deepseek-v4.1-flash-free`, `jev-1.13-free`) and returns `404` for
`/v1/embeddings`.

Everything else runs on CPU Python alone:

| App | Model needed | What works without one |
| --- | --- | --- |
| Noplag | none | winnowing fingerprints (k-gram + hash) and langdetect |
| SearXNG | none | plain metasearch |
| AEGIS | none for its core | 2 of 8 capabilities ready: file parsing, text-overlap against your corpus, Crossref citations. Paraphrase, AI detection and spaCy grammar stay off (`aegis doctor` lists the extras) |
| Veritext | none in lite mode | see below |

Veritext's `up` command is `veritext-lite`, not `uv run --project .`. The
project's default dependencies pull **torch (~2.5 GB)**; the launcher instead
builds `~/.local/share/hdf/content-integrity/veritext/.venv-lite` (~340 MB,
mostly scipy/numpy/sklearn) by installing the package with `--no-deps` plus the
`[lite]` + `[api]` extras. Verified on this machine: imports work, the
winnowing engine and REST API run, `/submit` completes and writes a report.
AI detection falls back to `stylometry_only` (`reduced_confidence=true`,
~77.5% accuracy per Veritext's own README) instead of the neural ensemble.

```bash
veritext-lite --port 8300      # build the venv if missing, then serve
veritext-lite --rebuild        # wipe and rebuild the venv
```

### Direct CLI checks

```bash
aegis report draft.md                     # plagiarism + AI signals + citations
aegis analyze draft.md --offline --no-venue-check   # fast offline pass
aegis index add draft.md --label "v1"     # add to the local self-plagiarism index
aegis index summary                       # what is in the index
aegis doctor                              # which capabilities are ready
```

AEGIS's AI-text column is its built-in stylometric/statistical signal, not an
LLM call. For a written AI-text judgement, use `check_ai_text` over MCP (below).

## The MCP tools

`content-integrity` (always registered for Claude Code, OpenCode and Claude
Desktop):

| Tool | Arguments | What it returns |
| --- | --- | --- |
| `integrity_status` | — | What is installed, which apps are up, which model answers AI-text questions, and the honesty note |
| `integrity_report` | `text` or `file_path`, `sources`, `explain` | AEGIS report + analysis, Noplag check when it is up, a 100MilionSeek AI-text judgement, and an optional plain-language explanation |
| `check_ai_text` | `text` or `file_path`, `explain` | AEGIS signals + a 100MilionSeek `verdict` / `signals` / `confidence` / `next step` |
| `ask_100milionseek` | `prompt` | A direct call to the 100MilionSeek model (fact-check, rewrite, review) |
| `check_citations` | `file_path` | AEGIS citation/quotation pass only (skips the expensive checks) |
| `index_add` | `file_path`, `label` | Adds a document to AEGIS's local index |
| `index_status` | — | Summary of the local index |

`aegis-integrity` is also registered on its own and exposes AEGIS's native
tools (`aegis_analyze_paper`, `aegis_check_citations`, `aegis_integrity_report`,
`aegis_index_add`, …) — same engine, no wrapper.

Every AI-text judgment and `explain` answer is a 100MilionSeek call, made
through the local LiteLLM proxy at `http://127.0.0.1:8787/v1` with model
`deepseek-v4.1-flash-free` (the proxy routes it to 100MilionSeek). That is the
same proxy and key Claude Code and Desktop already use. Override with
`CI_LLM_BASE_URL`, `CI_LLM_MODEL` and `CI_LLM_KEY_FILE`; the key is read from
`~/.config/secrets/litellm.key` and never printed. The model is asked for a
qualitative verdict and reasons, **not** a percentage, so nobody mistakes it
for a calibrated detector score.

## What each engine can and cannot see

| Engine | Sees | Does **not** see |
| --- | --- | --- |
| AEGIS | the document, its bibliography, and the local index you build | the web, journals, paywalled papers |
| Noplag | the corpus you ingest (`ingest_folder.py`, `POST /v1/corpus/documents`) | anything outside that corpus |
| Plagcheck | the web results its search backend returns | full-text paywalled sources; paraphrases beyond its classifier |
| Veritext | the text plus its own AI signals; semantic matches are excluded from the headline score by design | the web |
| 100MilionSeek judgement | the ~6000-character sample of the text | any comparison at all — it is a model opinion, not a matcher |

AI-text signals have real false-positive rates, especially on non-native
English and on heavily edited human text — and an LLM asked to judge "does
this read as AI" has its own biases. Treat the answer as a lead to look
closer, never as proof. AEGIS ships with only two of eight capabilities ready
offline (`aegis doctor`); its `[ml]` and `[nlp]` extras add sentence
embeddings, spaCy and faiss at a cost of several GB and are deliberately not
installed.

### Optional CPU classifiers (off by default)

The Desklib and Vanguard Hugging Face classifiers are CPU transformer models:
~1.6 GB of weights each plus torch — slow on a laptop. They are **not**
installed by default and nothing above needs them. If you ever want them:

```bash
scripts/install-content-integrity-mcp --with-local-models   # ~1.2 GB torch + CLI
CI_LOCAL_MODELS=1 content-integrity-mcp                     # only then do they run
```

`ai-detect FILE [--json] [--model desklib|vanguard|both]` scores the text in
~350-word windows and prints P(AI) per window. The weights download from
Hugging Face on first run.

## Apps that are documented but not installed

These were on the shortlist and are not services here:

- **Binoculars** (`ahans30/Binoculars`) and **Fast-DetectGPT**
  (`baoguangsheng/fast-detect-gpt`) — research code, each needs a pair of large
  models and a GPU to be usable; not a service, not wired into an MCP.
- **TextReuse** (`ropensci/textreuse`, CRAN `textreuse` 1.0.2) — an R package.
  R is not installed on this machine and needs sudo to add; `aegis` covers the
  same n-gram overlap ground in Python.
- **Local AI Detector** (`fredgaffey/local-ai-detector`) — a Chrome/Firefox
  browser extension, so it cannot be an MCP server.
- **Copyleaks, GPTZero, Turnitin** — paid and closed; not installed.

## Wiring

| Surface | How the servers get there |
| --- | --- |
| Claude Code | `manifest/claude-mcp.tsv` → `scripts/install-claude-mcp` writes `~/.claude.json` |
| OpenCode | the same manifest row is mirrored to `mcp.servers` by `scripts/opencode-mcp` |
| Claude Desktop | `scripts/install-desktop-mcp` merges the same manifest into `~/.config/Claude/claude_desktop_config.json` |

All three are run by the bootstrap's MCP step (`5`). Desktop needs a restart
after the first write; the file is backed up beside itself (mode 600) and
unknown keys are kept.

The runtime comes from the packages step (`3`):

- `aegis-integrity` — pipx, gives `aegis` and `aegis-mcp`;
- `content-integrity-mcp` — `scripts/install-content-integrity-mcp` creates
  `~/.local/share/hdf/content-integrity-venv` (mcp 2.x). That is all the
  default path needs.

`scripts/install-content-integrity-mcp --check` reports whether that venv is
ready.

## Honest limits

- This is a gate, not a certificate. A clean report means "nothing found by
  these engines against what they can see", not "original and human-written".
- AEGIS offline mode compares against the local index only. Run
  `aegis index add` on your own earlier work to catch self-plagiarism.
- Veritext's API needs an `X-API-Key` header (`vt_live_…` keys live hashed in
  `data/config/api_keys.json`); create one before calling `/submit`.
- Noplag answers on `/v1` only after a corpus is ingested; an empty corpus
  returns zero matches for everything.
- The 100MilionSeek path needs the LiteLLM proxy up (`systemctl --user status
  litellm-proxy.service`) and the model's key present; without it the tool
  reports the call as failed rather than guessing a verdict.
