# Claude Code and Claude Desktop on LiteLLM

Date: 2026-12-17
Status: approved (scope and auth decided), ready to plan

## Intent

Two agents on this machine cannot reach a working model today:

- **Claude Code** has no Anthropic subscription and no Anthropic-protocol
  provider. 100MilionSeek serves only OpenAI `/v1/chat/completions` and returns
  `404 Unknown endpoint` for `/v1/messages`.
- **Claude Desktop** is wired to a hand-written 8787 alias proxy
  (`configs/tokenharbor/claude-proxy.py`) that only rewrites a model name and
  forwards to Token Harbor. It is 10 KB of bespoke code, it can never serve a
  second provider, and it is a `WantedBy=default.target` user service with no
  `StartLimitBurst` — a missing key becomes an endless 2 s restart loop.

Both are solved by one loopback LiteLLM instance that starts at boot. It
replaces the 8787 proxy entirely and exposes every provider this machine needs
as an Anthropic-shaped alias.

Scope, decided with the user:

- **In:** Claude Desktop and Claude Code. One LiteLLM service replaces the old
  proxy on the same port, so the Claude Desktop 3P config keeps working with a
  one-line change.
- **Out:** Codex, OpenCode, Qwen, MiMo and Command Code keep talking to the
  providers' native OpenAI APIs. Routing them through LiteLLM would make one
  service a single point of failure for every agent, and rewrite working
  configs for no benefit.

## Why this is possible at all

Verified live on 2026-12-17, against the real keys:

| Capability | Result |
| --- | --- |
| 100MilionSeek tool calling (`tools`, `tool_choice`) | works, `finish_reason: tool_calls` |
| LiteLLM `POST /v1/messages`, OpenAI-compatible upstream | works, `tool_use` block correct |
| LiteLLM `POST /v1/messages`, native `anthropic/` upstream | works, forwards as-is |
| LiteLLM streaming SSE (`message_start` … `message_stop`) | works on both upstream kinds |
| Two providers as two aliases in one instance | works, both listed at startup |
| Auth via `x-api-key` (Claude Code) | works |
| Auth via `Authorization: Bearer` (Claude Desktop helper) | works |
| Wrong token | `401` |
| Claude Code `-p`, `Read`, `Write`, `Edit`, `Bash` | works |
| Unit directives that hold in user scope (`ProtectSystem=strict`, `NoNewPrivileges`) | works (`/usr`,`/etc` writes denied, `NoNewPrivs: 1`) |
| `ProtectHome` and `PrivateTmp` in a **user** unit | **no-op** — home still shows 83 entries, a host `/tmp` marker is visible; both work only as system units |
| Loopback bind with explicit `--host 127.0.0.1` | `LISTEN 127.0.0.1:8787`, not `0.0.0.0` |
| Key in `ps` args or `journalctl` | absent |

Two non-obvious findings drove the design:

1. LiteLLM's `openai/` prefix routes `/v1/messages` to the upstream Responses
   API, which 100MilionSeek does not serve (`404`). The
   `openai/chat_completions/` prefix forces the chat-completions bridge.
2. Claude Code rejects model IDs that do not look Anthropic-shaped, so every
   alias must be named like `claude-*`. A non-Anthropic alias still works but
   logs `claude-code:unrecognized_model` on every request; aliases are therefore
   named `claude-<provider>` by convention.

## Approaches considered

1. **One LiteLLM service for both agents (chosen).** Boot-time systemd user
   service, two aliases, both auth schemes. Verified end to end. Costs ~200 MB
   RAM and ~20 s startup. No translation code to maintain.
2. **Keep `claude-proxy.py` for Desktop, add LiteLLM for Claude Code.** Two
   services, two ports, two configs, and the Desktop proxy still cannot serve a
   second provider. Rejected: the user asked to delete the old one.
3. **Route every agent through LiteLLM.** One place for all providers, but a
   single point of failure for six agents and a rewrite of five working configs.
   Rejected by the user in favour of option 1.
4. **Wait for an Anthropic-protocol provider.** Rejected: the machine has none
   for 100MilionSeek, and the user needs Claude Code now.

## Design

### One service, two aliases

`configs/litellm/config.yaml` → `~/.config/litellm/config.yaml`:

```yaml
model_list:
  # Claude Desktop: native Anthropic upstream, alias kept from the old proxy so
  # the existing 3P config and key helper need no model change.
  - model_name: claude-sonnet-5
    litellm_params:
      model: anthropic/deepseek-v4.1-flash:free
      api_base: https://tokenharbor.ai
      api_key: os.environ/TOKENHARBOR_KEY
      drop_params: true
  # Claude Code: OpenAI-only upstream bridged to the Anthropic protocol.
  - model_name: claude-100milionseek
    litellm_params:
      model: openai/chat_completions/deepseek-v4.1-flash-free
      api_base: https://100milionseek.top/v1
      api_key: os.environ/MILIONSEEK_KEY
      drop_params: true
litellm_settings:
  anthropic_messages_estimate_initial_input_tokens: true
```

Adding a provider later is one `model_list` entry plus one environment line in
the launcher. That is the whole extensibility story; no code.

### Port: 8787, unchanged

The old proxy listens on 8787 and the Claude Desktop 3P config points at
`http://127.0.0.1:8787`. Keeping the port means the Desktop side changes in one
field only (the credential helper), not the gateway URL or the alias.
Nothing else on this machine uses 8787 (checked: only
`~/.config/Claude-3p/configLibrary/*.json`).

### Two auth schemes, one token

- Claude Code sends `x-api-key` (from `apiKeyHelper`).
- Claude Desktop sends `Authorization: Bearer` (from `inferenceCredentialHelper`).

LiteLLM accepts both against the same master key — verified. Both helpers print
the same local token, so there is exactly one secret to rotate.

**The local token is new and separate from every upstream key**, decided with the
user: `~/.config/secrets/litellm.key`, generated once by the installer when
missing (`openssl rand -hex 32`, mode 600), never committed, never printed. Using
an upstream key as the local proxy password would mean the proxy password leaks
whenever that provider key is shared.

### Launcher

`configs/litellm/run-proxy.sh` (committed `100755`) → `~/.config/litellm/run-proxy.sh`:

- reads `~/.config/secrets/litellm.key` for `LITELLM_MASTER_KEY`;
- reads `tokenharbor.key` and `milionseek.key` for the upstream keys, exporting
  them as `TOKENHARBOR_KEY` / `MILIONSEEK_KEY`;
- fails loudly on any missing or empty key, naming the file;
- `exec`s `litellm --config ... --host 127.0.0.1 --port 8787`.

`Environment=` cannot read a file and `EnvironmentFile=` needs `KEY=VALUE`, while
these key files are bare keys. The launcher is the smallest thing that works and
is already the established pattern (`configs/hcnsec/bin/claude-relay`). The
`--host 127.0.0.1` flag lives inside the launcher so it cannot be forgotten:
LiteLLM's default is `0.0.0.0` (`proxy_cli.py:1031`).

### Service, starting at boot

`configs/litellm/litellm-proxy.service` → `~/.config/systemd/user/`:

```
[Unit]
Description=LiteLLM Anthropic-protocol proxy for Claude Code and Claude Desktop
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=%h/.config/litellm/run-proxy.sh
Restart=on-failure
RestartSec=2
StartLimitIntervalSec=60
StartLimitBurst=5
NoNewPrivileges=yes
ProtectSystem=strict

[Install]
WantedBy=default.target
```

Two hardening findings that change the unit, both measured on this machine:

- **`ProtectHome` and `PrivateTmp` do nothing in a *user* unit.** Measured in
  `systemd-run --user`: with both set, the process still saw all 83 `$HOME`
  entries and a marker file placed in host `/tmp`; as a system unit they work
  (home 0 entries). `NoNewPrivileges` and `ProtectSystem=strict` *do* hold in
  user scope (`NoNewPrivs: 1`, `/usr` and `/etc` writes denied). So the Token
  Harbor unit's `ProtectHome=read-only`, `PrivateTmp=yes` and `ReadOnlyPaths` were
  always no-ops here, and the new unit should not pretend otherwise. The honest
  boundary is that the proxy runs as the user with a loopback-only listener; a
  real filesystem jail needs a privileged system unit, which is out of scope for
  a dotfiles-managed user service.
- **`Restart=on-failure` with no `StartLimitBurst`** turns a missing or empty
  key into an endless 2 s restart loop. Add `StartLimitIntervalSec=60` /
  `StartLimitBurst=5` so systemd gives up and reports the failure once.

The unit therefore keeps only the directives that are actually real in user
scope.

Boot behaviour, exactly like the proxy it replaces: `enable` plus
`loginctl enable-linger` (already on for this user), so the service comes up
before login and restarts on failure. No manual start, ever.

### Admin surface (the real remaining risk)

The helper prints the **master** key. LiteLLM uses that same key for its admin
endpoints (`/key/*`, `/model/info`) on 8787, so any local process that can run
the helper gets upstream spend *and* proxy admin. Recorded as a known limitation
of a single-secret loopback setup, not solved here. The user chose a separate
local key (not the upstream key) so the *upstream* secrets are never the proxy
password; limiting the master key to `/v1/messages` only (LiteLLM virtual keys
with per-route permissions) was considered and rejected as more moving parts than
the loopback threat justifies. Revisit if anything untrusted runs locally.

### Removing the old proxy

Deleted, not disabled — the user asked for it gone, and two proxies on 8787
cannot coexist:

- `configs/tokenharbor/claude-proxy.py`
- `configs/tokenharbor/tokenharbor-claude-proxy.service`
- `scripts/install-claude-proxy`
- their `manifest/links.tsv` rows

**Removing the rows is not enough.** `link_apply_manifest` only applies rows; it
never prunes, so deleting a row leaves the live symlink dangling
(`~/.config/systemd/user/tokenharbor-claude-proxy.service` →
a now-missing file, and the same for `~/.config/tokenharbor/claude-proxy.py`).
The new installer must therefore, explicitly and idempotently:

1. `systemctl --user disable --now tokenharbor-claude-proxy.service` (ignore
   "not loaded"),
2. `rm -f` the unit symlink and `~/.config/tokenharbor/claude-proxy.py`,
3. `systemctl --user daemon-reload` and `reset-failed`.

Ordering matters: stop the old unit **before** binding 8787, or the new service
fails to bind.

Docs and UI that mention the old proxy and must be updated in the same change:

- `bootstrap.sh:52` (`--services` help text says "Claude Desktop proxy"),
- `README.md:430-446` (installer name, unit name, `/health` URL),
- `configs/tokenharbor/README.md:27-31,121-173,199-202` (proxy section and the
  earlier "Claude Desktop alias proxy" mention),
- `bin/hdf:52,74` (menu label "Install and start the Claude proxy").

Superseded design/plan docs stay as written, with a one-line status header
instead of a rewrite: `docs/superpowers/specs/2026-12-03-multi-provider-and-proxy-autostart-design.md:213-263`
and `docs/superpowers/plans/2026-12-02-hassan-dot-files-core.md:57,258-260,302,393-394,465`
describe the removed proxy; add `Status: superseded by 2026-12-17-litellm-proxy-for-claude-design.md`
to each so a reader is not misled into reinstalling it.

Kept, because they are the provider's own wiring, not the proxy:

- `configs/tokenharbor/key-helper.sh` — **must keep printing the Token Harbor
  key**. It is shared: `configs/agents/codex/config.toml:10`,
  `configs/tokenharbor/claude-settings.json:3` (`th-claude`) and all four
  `bin/th-*` wrappers call it to reach `tokenharbor.ai` directly. Repointing it at
  `litellm.key` would break Codex and every `th-*` command. A **new** helper is
  added instead: `configs/litellm/key-helper.sh`, which prints `litellm.key`, and
  the Claude Desktop 3P config's `inferenceCredentialHelper` is pointed at it.
- `configs/tokenharbor/claude-settings.json`, `env.sh`, `bin/th-*` — the `th-*`
  direct-to-provider profile, unrelated to the proxy.

### Claude Desktop wiring

The app-managed file is
`~/.config/Claude-3p/configLibrary/<id>.json`. It is **not rewritten
wholesale** by bootstrap (the app owns the file and its other fields); exactly
one field is set by the installer, backed up first, and skipped when already
correct. Two fields are involved:

- `inferenceGatewayBaseUrl` stays `http://127.0.0.1:8787` — unchanged, which is
  why the port is kept.
- `inferenceCredentialHelper` changes from
  `~/.config/tokenharbor/key-helper.sh` to `~/.config/litellm/key-helper.sh`.
  This one line **is** a live config edit and cannot be avoided: the old helper
  prints the upstream key, and LiteLLM needs the local token. It is a single
  documented `jq`/`python3` edit in the installer, backed up first, and skipped
  when the value is already correct. `inferenceGatewayAuthScheme: bearer` and
  `inferenceModels: [claude-sonnet-5]` both keep working unchanged.

So "zero config changes" is **false** and is not claimed: the Desktop side needs
exactly one field changed, because the credential source changes. Everything else
— URL, scheme, alias — is preserved by keeping the port and the alias name.

### Wiring Claude Code

`providers/catalog.toml` gains an `anthropic_base_url` and a `claude_model`:

```toml
[providers.milionseek]
anthropic_base_url = "http://127.0.0.1:8787"
claude_model = "claude-100milionseek"
```

`provider_catalog.link_rows` then generates `milionseek-claude`, and
`provider-switch` writes `ANTHROPIC_BASE_URL`, the four model variables, the
context window and an `apiKeyHelper` into `~/.claude/settings.json`.

**The `apiKeyHelper` needs one catalog change.** Today
`provider-switch:340` writes
`cat "$HOME/.config/secrets/<key_file>"`, i.e. the *upstream* key. Pointed at
LiteLLM that token is rejected with `401`, because the proxy only accepts its own
master key. The catalog therefore gains a third optional field,
`claude_key_file`, and `provider-switch` uses it for the helper when present:

```toml
[providers.milionseek]
anthropic_base_url = "http://127.0.0.1:8787"
claude_model = "claude-100milionseek"
claude_key_file = "litellm.key"
```

This requires edits in existing code paths, all landing in **one commit** (the
catalog is loaded and validated at import, so a lone TOML edit makes every
provider command fail with `unknown field`):

- `lib/provider_catalog.py:46` — add `claude_key_file` to `OPTIONAL_FIELDS`;
- validate it with the existing `KEY_FILE_RE` (`:38`), same as `key_file`;
- `render_catalog` (`:258`) — render it after `claude_model`;
- `configs/provider-switch/bin/provider-switch:340` — use `claude_key_file`
  when present, else today's `key_file`;
- `provider-switch:321`'s preflight check must also test the helper's key file,
  otherwise a missing `litellm.key` yields an empty `cat` and a silent `401`
  instead of a clear error;
- `scripts/providers` `list_tsv` columns (`:183-184`) and the `add` prompt
  (`:235`) — include the new field so sync/add stay in step.

Providers without the field keep today's behaviour exactly.

`default-claude` already removes the model and helper keys, so official login
keeps working (`official-agents:56-57,61-62`).

Consequences to handle, not discover later:

- **The regenerated `manifest/links.tsv` must be committed.** `link_rows` only
  reaches it through `scripts/providers sync --apply`; default `bootstrap.sh`
  runs `step_links` but not `step_providers`, so a fresh machine needs the row
  already tracked.
- **`~/.claude/settings.json` is a symlink into this repo** (`links.tsv:38`) and
  `provider-switch` resolves it before writing, so a switch edits the tracked
  file and leaves a `settings.json.bak.<ts>.*` beside it. Pre-existing for every
  `<provider>-claude`; the design does not pretend otherwise and never switches
  providers during bootstrap.
- **`claude-100milionseek` still logs `claude-code:unrecognized_model`.** It is a
  cosmetic warning on a working path; the alias must stay Anthropic-shaped, and
  the name is accurate. Recorded, not "fixed" by lying about the model.

### Bootstrap wiring

- `step_services` currently hardcodes one installer (`bootstrap.sh:207-218`).
  It becomes a single guarded call to `install-litellm-proxy`. The current
  "missing executable → `log_err` and fail" behaviour is kept for the new
  installer, so a broken checkout is still a hard failure.
- **`--services` runs alone does not run `step_links`** (`bootstrap.sh:325-337`),
  so the installer must still check "unit not linked yet" and print the same
  `Run bootstrap.sh --links first.` hint the old installer did
  (`install-claude-proxy:44-48`).
- New `scripts/install-litellm-proxy`: generate `litellm.key` if absent, stop and
  remove the old proxy (see above), enable and restart the new unit, best-effort
  linger, then health-check. It must accept `--dry-run` (bootstrap calls the
  installer that way at `bootstrap.sh:213-214`) and `--no-linger` for parity with
  `install-claude-proxy`; `--dry-run` prints the commands and changes nothing.

**Key-generation ordering.** `step_secrets` runs at `bootstrap.sh:321`, before
`step_services` at `:336`. `check_secrets` (`lib/secrets.sh:10-13`) only warns and
increments `SECRETS_MISSING`, surfaced by `step_summary` (`bootstrap.sh:308`), and
it has no "will be generated" state. Two options; the plan takes the second:

1. teach `check_secrets` a `generated` column — more surface for one key;
2. keep `secrets.tsv` honest and accept that a *fresh* run prints one "missing
   or empty key: litellm.key" warning before `step_services` creates it. The
   installer then re-checks and the final state is correct.

The key is created atomically: write to a `mkstemp` file in the same directory,
`chmod 600`, then `os.replace` — the pattern `provider_catalog.atomic_write`
already uses (`lib/provider_catalog.py:213-220`), so there is no umask window and
no partially written key.

Health check must allow LiteLLM's ~20 s startup. The old installer polled
20 × 0.5 s ≈ 10 s, which would report a false failure. Use `systemctl is-active`
first so a crash fails fast, then poll `GET /health/liveliness` for up to 60 s,
then one `POST /v1/messages` that must return `200`.

### Links to add

`manifest/links.tsv` gains rows for `configs/litellm/config.yaml`,
`configs/litellm/run-proxy.sh`, `configs/litellm/key-helper.sh` and
`configs/litellm/litellm-proxy.service` (→
`~/.config/systemd/user/litellm-proxy.service`), mirroring the Token Harbor
block it replaces.

No `shims.tsv` row is added for the new helper: both consumers use absolute
paths (Claude Desktop stores `/home/.../key-helper.sh` in its config, and
`apiKeyHelper` is written as `cat "<abs path>"` by `provider-switch:340`), so a
`~/.local/bin` shim would be dead weight. `tokenharbor-key-helper` stays because
Codex's `auth.command` and `th-claude` call it by name.

### Packaging

`manifest/packages.tsv` gains two rows:

- `pipx` — `command -v pipx`, `sudo apt-get install -y pipx`, kind `apt`.
- `litellm` — `command -v litellm`, `pipx install litellm==1.112.1`, kind
  `custom`, empty update field. Pinned to the verified version; a proxy bump is a
  deliberate act.

### Secrets

`manifest/secrets.tsv` gains `~/.config/secrets/litellm.key` with a description
saying it is local-only and generated, so `check_secrets` reports it missing on a
fresh machine until the installer runs. The installer creates it before the
service starts.

## Goals

- One `litellm-proxy.service` starts at boot, on 8787, loopback only.
- Claude Desktop works after **one** app-managed field change
  (`inferenceCredentialHelper`), applied and backed up by the installer.
- `milionseek-claude` runs Claude Code with tools, streaming and edits.
- The old `claude-proxy.py` and its unit, installer and links are gone from the
  repo and from the machine.
- `bash bootstrap.sh` on a fresh machine reproduces all of it.
- No upstream key is used as the local proxy password; no key in the repo, unit,
  logs or process args.

## Non-goals

- Routing Codex, OpenCode, Qwen, MiMo or Command Code through LiteLLM.
- Making 100MilionSeek speak Anthropic natively.
- Rewriting the Claude Desktop app-managed 3P config beyond the single
  `inferenceCredentialHelper` field the installer sets (backed up first).
- `/v1/messages/count_tokens`: LiteLLM returns `404`; Claude Code falls back to
  estimates. Known limitation.
- A general-purpose multi-provider router UI. Aliases in one YAML is the whole
  feature.

## Anti-goals

- A repo-committed or hardcoded key.
- A proxy on anything but loopback.
- An unauthenticated proxy (the `LITELLM_DANGEROUSLY_PERMIT_WEAK_OR_UNSET_MASTER_KEY`
  escape hatch is not used).
- Two proxies competing for 8787.
- Silently changing a live provider selection during bootstrap.

## Constraints

- Claude Code 2.1.334; LiteLLM 1.112.1 (pipx, Python 3.14); Ubuntu 26.04.
- Claude Desktop's 3P config lives outside the repo; only the one
  `inferenceCredentialHelper` field is set by the installer (see above).
- The provider is OpenAI-only for 100MilionSeek; `openai/chat_completions/` is
  required. Token Harbor is Anthropic-native; `anthropic/` forwards.
- Repo rules: branch and PR, never straight to `main`.

## Verification

Already proven by hand (table above). The plan repeats it through the installed
service, not throwaway scripts:

1. `systemctl --user is-active litellm-proxy` is `active`, and
   `systemctl --user is-enabled litellm-proxy` is `enabled`.
2. `ss -lnt` shows `127.0.0.1:8787`, not `0.0.0.0:8787`.
3. `GET /health/liveliness` returns 200.
4. `POST /v1/messages` with `x-api-key` and alias `claude-100milionseek`: `200`.
5. Same with `Authorization: Bearer`: `200`.
6. Wrong token: `401`.
7. Key absent from `ps` args and from `journalctl --user -u litellm-proxy`.
8. `milionseek-claude -p "..."` answers; in-session `Read` then `Edit` changes a
   file.
9. `litellm-key-helper` prints the local token; `tokenharbor-key-helper` still
   prints the **upstream** Token Harbor key (Codex and `th-*` unchanged).
10. The old unit is gone: `systemctl --user status tokenharbor-claude-proxy`
    fails, and `~/.config/tokenharbor/claude-proxy.py` no longer exists.
11. After a simulated reboot (`systemctl --user stop` then `start`, or a real
    reboot if the user permits), the service comes back on its own.
12. The old unit's symlinks are gone: `~/.config/systemd/user/tokenharbor-claude-proxy.service`
    and `~/.config/tokenharbor/claude-proxy.py` do not exist (no dangling links).
13. `systemctl --user status tokenharbor-claude-proxy` says "could not be
    found", and `ss -lnt` shows 8787 bound by `litellm`, not by `python3`.

## Decisions recorded

- **Scope:** Claude Desktop + Claude Code only. Other agents keep native APIs.
- **Auth:** a new `litellm.key` is the local proxy password; upstream keys stay
  upstream.
- **Port:** 8787, so Claude Desktop keeps its gateway URL and alias.
- **Alias names:** `claude-*` prefix, because Claude Code requires it.
- **Deletion over deprecation:** the old proxy is removed, not kept alongside.
- **Desktop 3P helper path:** the app-managed config *is* edited — one field,
  `inferenceCredentialHelper` → `~/.config/litellm/key-helper.sh` — backed up
  first. `configs/tokenharbor/key-helper.sh` is left untouched, so Codex and the
  `th-*` wrappers keep working.
- **`claude_key_file` catalog field:** added to the existing optional-field
  whitelist so `provider-switch` points `apiKeyHelper` at `litellm.key`. Chosen
  over special-casing `milionseek-claude`, because a second loopback-backed
  provider would otherwise need the same special case again.

## Left to the builder

- Exact README wording and the `hdf` menu label.
- Whether the health check should also assert both aliases are listed.
- Whether `litellm.key` should have a documented rotate command, or just be
  deleted and regenerated by the installer.
- `ProtectHome` in user units is a no-op: decide whether to accept the
  user-scope boundary or add a privileged system unit later. Not in this change.
