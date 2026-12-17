# LiteLLM proxy for Claude Code and Claude Desktop — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the hand-written 8787 alias proxy with one boot-time LiteLLM user service that serves Claude Desktop (`claude-sonnet-5` → Token Harbor) and Claude Code (`claude-100milionseek` → 100MilionSeek) on the same loopback port, and delete the old proxy everywhere.

**Architecture:** `configs/litellm/` ships a YAML `model_list`, a launcher that reads bare key files into env vars and `exec`s `litellm --host 127.0.0.1 --port 8787`, a key helper that prints the local token, and a hardened user unit. `scripts/install-litellm-proxy` generates the local key, tears down the old unit and its dangling symlinks, points Claude Desktop's one `inferenceCredentialHelper` field at the new helper, then enables, restarts and health-checks. `providers/catalog.toml` gains `anthropic_base_url`, `claude_model` and a new `claude_key_file` so `milionseek-claude` writes an `apiKeyHelper` that returns the **local** token, not the upstream key.

**Tech Stack:** LiteLLM 1.112.1 (pipx, Python 3.14), systemd user units, bash 5, Python 3 stdlib, TOML/YAML, Claude Code 2.1.334.

**Spec:** `docs/superpowers/specs/2026-12-17-litellm-proxy-for-claude-design.md`

## Global Constraints

- Branch `feat/claude-agent-parity` (worktree `~/Desktop/coding/hassan-dotfiles-worktrees/claude-agent-parity`, based on `main` @ `8dd8dfe`). Never commit to `main`.
- The repo has **no test framework and no CI**. Do not introduce one. Every task's verification is a shell command with an expected output, in the style the repo already uses.
- Never print a key value. Verification commands print HTTP codes and file paths only.
- `configs/tokenharbor/key-helper.sh` is **not** modified. It supplies the upstream key to `codex`, `th-claude` and all four `th-*` wrappers.
- `~/.config/Claude-3p/configLibrary/*.json` is app-managed: back it up before writing, write atomically, and skip when the value is already correct.
- Do not run `bootstrap.sh` from the worktree during verification: `step_links` would repoint every live symlink in `$HOME` at the worktree. Link only the four `configs/litellm/` rows by hand (Task 12).
- Every commit is small and self-contained; the catalog field and its consumers land together (Task 4) because `provider-switch` validates the catalog at import.

---

### Task 1: Commit the approved design doc

**Files:**
- Add: `docs/superpowers/specs/2026-12-17-litellm-proxy-for-claude-design.md` (already written, untracked)

- [ ] **Step 1: Confirm it is the only untracked file**

```bash
git status --short
```
Expected: exactly `?? docs/superpowers/specs/2026-12-17-litellm-proxy-for-claude-design.md`.

- [ ] **Step 2: Commit**

```bash
git add docs/superpowers/specs/2026-12-17-litellm-proxy-for-claude-design.md
git commit -m "docs: design the LiteLLM proxy for Claude Code and Desktop"
```

---

### Task 2: `claude_key_file` in the catalog module

**Files:**
- Modify: `lib/provider_catalog.py` (`OPTIONAL_FIELDS` at :46, validation after `claude_model` at :124, `render_catalog` at :258)

**Interfaces:**
- Produces: catalog entries may carry an optional `claude_key_file` (bare file name, same rules as `key_file`). `validate_provider` normalizes it; `render_catalog` emits it immediately after `claude_model`.

- [ ] **Step 1: Add the field to the allow-list**

```python
OPTIONAL_FIELDS = {"anthropic_base_url", "claude_model", "claude_key_file"}
```

- [ ] **Step 2: Validate it with the same rules as `key_file`**

Insert directly after the `claude_model` block (`:124`):

```python
    if "claude_key_file" in spec:
        claude_key_file = spec["claude_key_file"]
        if (
            not isinstance(claude_key_file, str)
            or not KEY_FILE_RE.match(claude_key_file)
            or "/" in claude_key_file
            or "\\" in claude_key_file
        ):
            raise ProviderError(f"{provider_id}: claude_key_file must be a bare file name")
        normalized["claude_key_file"] = claude_key_file
```

- [ ] **Step 3: Render it after `claude_model`**

```python
        if "claude_key_file" in spec:
            lines.append(
                f"claude_key_file = {json.dumps(spec['claude_key_file'], ensure_ascii=False)}"
            )
```

- [ ] **Step 4: Verify round-trip and rejection**

```bash
python3 - <<'PY'
import sys, tomllib
sys.path.insert(0, "lib")
import provider_catalog as p
c = p.load_catalog()
out = p.render_catalog(c)
assert tomllib.loads(out)["providers"] == c, "round-trip mismatch"
assert "claude_key_file" not in out, "no provider should have it yet"
try:
    p.validate_provider("x", {"name": "x", "openai_base_url": "https://x/v1",
        "key_file": "x.key", "env_key": "X_API_KEY", "model": "m", "context": 1024,
        "claude_key_file": "../evil"})
    raise SystemExit("expected rejection")
except p.ProviderError as exc:
    print("rejected:", exc)
print("ok", len(c), "providers")
PY
```
Expected: `rejected: x: claude_key_file must be a bare file name` then `ok 6 providers` (the catalog holds six providers; the point is that it loads and round-trips).

- [ ] **Step 5: Commit**

```bash
git add lib/provider_catalog.py
git commit -m "feat(providers): allow a separate Claude key file in the catalog"
```

---

### Task 3: `provider-switch` uses `claude_key_file` for `apiKeyHelper`

**Files:**
- Modify: `configs/provider-switch/bin/provider-switch` (`key_name` at :66, preflight at :321, helper line at :340)

**Interfaces:**
- Consumes: `spec.get("claude_key_file")`.
- Produces: for `agent == "claude"`, `apiKeyHelper` prints the file named by `claude_key_file` when present, else `key_file` (today's behaviour). The preflight check validates **both** files, so a missing `litellm.key` is a clear error, not a silent `401`.

- [ ] **Step 1: Add a helper-name accessor next to `key_name`**

```python
def claude_key_name(spec, provider):
    return spec.get("claude_key_file") or key_name(spec, provider)
```

- [ ] **Step 2: Check both key files in the preflight**

Replace the single preflight block (`:321`) with:

```python
    key = home / ".config" / "secrets" / key_name(spec, provider)
    if not add_mode and provider != "openai" and (not key.is_file() or not os.access(key, os.R_OK) or not key.read_text().strip()):
        raise ValueError(f"Missing or empty key: {key}")
    if agent == "claude" and not add_mode and spec.get("claude_key_file"):
        claude_key = home / ".config" / "secrets" / claude_key_name(spec, provider)
        if not claude_key.is_file() or not os.access(claude_key, os.R_OK) or not claude_key.read_text().strip():
            raise ValueError(f"Missing or empty key: {claude_key}")
```

- [ ] **Step 3: Point `apiKeyHelper` at the Claude key**

```python
        settings["apiKeyHelper"] = 'cat "$HOME/.config/secrets/' + claude_key_name(spec, provider) + '"'
```

- [ ] **Step 4: Verify the accessor directly**

The catalog has no `claude_key_file` yet (Task 4 adds it), so this task is proven by the accessor in isolation. The end-to-end assertion is Task 4 Step 6.

```bash
python3 - <<'PY'
import sys
sys.path.insert(0, "lib")
import provider_catalog as p
spec = p.validate_provider("t", {"name": "T", "openai_base_url": "https://x/v1",
    "key_file": "upstream.key", "env_key": "T_API_KEY", "model": "m",
    "context": 1024, "claude_key_file": "litellm.key"})
print("claude key:", spec.get("claude_key_file") or spec["key_file"])
PY
```
Expected: `claude key: litellm.key`.

- [ ] **Step 5: Commit**

```bash
git add configs/provider-switch/bin/provider-switch
git commit -m "feat(provider-switch): use the Claude key file for apiKeyHelper"
```

---

### Task 4: `scripts/providers` keeps `add`/`list` in step, and the catalog entry

**Files:**
- Modify: `scripts/providers` (`list_tsv` at :183, `add` prompt at :289, `add_argument` block at :376)
- Modify: `providers/catalog.toml` (`[providers.milionseek]`)

**Interfaces:**
- Consumes: `validate_provider` accepting `claude_key_file` (Task 2).
- Produces: `providers list --tsv` gains a `claude_key_file` column; `providers add --claude-key-file NAME` accepts it and preserves it on update.

- [ ] **Step 1: Add the TSV column**

```python
    columns = ("id", "name", "anthropic_base_url", "openai_base_url", "key_file",
               "env_key", "model", "claude_model", "claude_key_file", "context")
```
`bin/hdf:32` reads `id` and `name` from the first two fields, so appending a column is safe; `list --tsv` is not a stable public contract elsewhere in the repo.

- [ ] **Step 2: Add the CLI flag**

After `add.add_argument("--claude-model")`:

```python
    add.add_argument("--claude-key-file")
```

- [ ] **Step 3: Carry it through `add_provider`**

After the `claude_model` block (`:305`):

```python
    claude_key_file = args.claude_key_file
    if claude_key_file is None and update:
        claude_key_file = base.get("claude_key_file")
    if claude_key_file is not None:
        fields["claude_key_file"] = claude_key_file
```

- [ ] **Step 4: Add the catalog fields**

```toml
[providers.milionseek]
name = "100MilionSeek"
anthropic_base_url = "http://127.0.0.1:8787"
openai_base_url = "https://100milionseek.top/v1"
key_file = "milionseek.key"
env_key = "MILIONSEEK_API_KEY"
model = "deepseek-v4.1-flash-free"
claude_model = "claude-100milionseek"
claude_key_file = "litellm.key"
context = 198000
```

- [ ] **Step 5: Verify the whole chain loads and generates the command**

```bash
python3 - <<'PY'
import sys
sys.path.insert(0, "lib")
import provider_catalog as p
c = p.load_catalog()
spec = c["milionseek"]
assert spec["claude_model"] == "claude-100milionseek"
assert spec["claude_key_file"] == "litellm.key"
rows = dict((t, s) for s, t in p.link_rows(c))
assert rows["~/.local/bin/milionseek-claude"] == "configs/provider-switch/bin/provider-switch"
print("milionseek-claude generated;", len(c), "providers")
PY
python3 scripts/providers list --tsv | grep milionseek
```
Expected: `milionseek-claude generated; 8 providers` (count = catalog size) and a TSV row whose fields include `claude-100milionseek` and `litellm.key`.

- [ ] **Step 6: Verify the fake-HOME switch now writes the local helper**

```bash
set -u
tmp=$(mktemp -d); mkdir -p "$tmp/.claude" "$tmp/.config/secrets"
printf 'upstream\n' > "$tmp/.config/secrets/milionseek.key"
printf 'local-token\n' > "$tmp/.config/secrets/litellm.key"
printf '{"env":{}}\n' > "$tmp/.claude/settings.json"
HOME="$tmp" python3 configs/provider-switch/bin/provider-switch milionseek claude
python3 -c "import json,sys; d=json.load(open('$tmp/.claude/settings.json')); print(d['apiKeyHelper']); print(d['env']['ANTHROPIC_BASE_URL'], d['env']['ANTHROPIC_MODEL'])"
```
Expected:
```
cat "$HOME/.config/secrets/litellm.key"
http://127.0.0.1:8787 claude-100milionseek
```
Then remove the local key and confirm the preflight fails loudly:
```bash
rm "$tmp/.config/secrets/litellm.key"
printf '{"env":{}}\n' > "$tmp/.claude/settings.json"
HOME="$tmp" python3 configs/provider-switch/bin/provider-switch milionseek claude; echo "exit=$?"
rm -rf "$tmp"
```
Expected: `provider-switch: Missing or empty key: /tmp/.../.config/secrets/litellm.key`, `exit=1`. Do not pipe this command: `| tail` would report tail's status, not the script's.

- [ ] **Step 7: Commit**

```bash
git add scripts/providers providers/catalog.toml
git commit -m "feat(providers): point milionseek-claude at the local LiteLLM proxy"
```

---

### Task 5: `configs/litellm/` config, launcher and key helper

**Files:**
- Add: `configs/litellm/config.yaml`
- Add: `configs/litellm/run-proxy.sh` (mode `100755`)
- Add: `configs/litellm/key-helper.sh` (mode `100755`)

**Interfaces:**
- Produces: `run-proxy.sh` exports `LITELLM_MASTER_KEY`, `TOKENHARBOR_KEY`, `MILIONSEEK_KEY`, `LITELLM_LOCAL_MODEL_COST_MAP=True` and `exec`s `litellm` on `127.0.0.1:${LITELLM_PORT:-8787}`. Honours `LITELLM_BIN` and `LITELLM_CONFIG` so a test can run it on another port without touching the real service.

- [ ] **Step 1: Write `configs/litellm/config.yaml`**

```yaml
# Two Anthropic-shaped aliases served by one loopback LiteLLM instance.
# Claude Desktop uses claude-sonnet-5 (native Anthropic upstream, alias kept from
# the retired claude-proxy.py). Claude Code uses claude-100milionseek, bridged
# from an OpenAI-only upstream. Adding a provider is one entry plus one key read
# in run-proxy.sh.
model_list:
  - model_name: claude-sonnet-5
    litellm_params:
      model: anthropic/deepseek-v4.1-flash:free
      api_base: https://tokenharbor.ai
      api_key: os.environ/TOKENHARBOR_KEY
      drop_params: true
  - model_name: claude-100milionseek
    litellm_params:
          # openai/chat_completions/ is required: plain openai/ sends
      # /v1/messages to the Responses API, which 100MilionSeek answers 404.
      model: openai/chat_completions/deepseek-v4.1-flash-free
      api_base: https://100milionseek.top/v1
      api_key: os.environ/MILIONSEEK_KEY
      drop_params: true
litellm_settings:
  anthropic_messages_estimate_initial_input_tokens: true
```

- [ ] **Step 2: Write `configs/litellm/run-proxy.sh`**

```bash
#!/usr/bin/env bash
# Launch the loopback LiteLLM proxy.
#
# systemd cannot pass a bare key file: Environment= cannot read a file and
# EnvironmentFile= needs KEY=VALUE. This launcher is the smallest thing that
# works, and it keeps --host 127.0.0.1 inside the command so a 0.0.0.0 bind
# (LiteLLM's default) cannot happen by forgetting a flag.
set -euo pipefail

secrets="${LITELLM_SECRETS_DIR:-$HOME/.config/secrets}"

read_key() {
  local name="$1" file value
  file="$secrets/$name"
  if [[ ! -r "$file" ]]; then
    printf 'litellm: missing key file: %s\n' "$file" >&2
    exit 1
  fi
  value="$(tr -d '\r\n' < "$file")"
  if [[ -z "$value" ]]; then
    printf 'litellm: empty key file: %s\n' "$file" >&2
    exit 1
  fi
  printf '%s' "$value"
}

LITELLM_MASTER_KEY="$(read_key litellm.key)"
TOKENHARBOR_KEY="$(read_key tokenharbor.key)"
MILIONSEEK_KEY="$(read_key milionseek.key)"
export LITELLM_MASTER_KEY TOKENHARBOR_KEY MILIONSEEK_KEY

# Without this LiteLLM fetches the model cost map from raw.githubusercontent.com
# on every start: ~22 s when the network is up, and a timeout when it is not.
# Measured on this machine: 13 s with the flag, 22 s without.
export LITELLM_LOCAL_MODEL_COST_MAP=True

litellm_bin="${LITELLM_BIN:-$HOME/.local/bin/litellm}"
if [[ ! -x "$litellm_bin" ]]; then
  printf 'litellm: not installed at %s\n' "$litellm_bin" >&2
  exit 1
fi

exec "$litellm_bin" \
  --config "${LITELLM_CONFIG:-$HOME/.config/litellm/config.yaml}" \
  --host 127.0.0.1 \
  --port "${LITELLM_PORT:-8787}"
```

- [ ] **Step 3: Write `configs/litellm/key-helper.sh`**

```sh
#!/bin/sh
# Print the local LiteLLM master key.
# Claude Desktop calls this as its helper script; provider-switch writes the same
# path into Claude Code's apiKeyHelper. It is NOT the upstream provider key: see
# ~/.config/tokenharbor/key-helper.sh for that one.
set -eu

key_file="${LITELLM_KEY_FILE:-$HOME/.config/secrets/litellm.key}"
if [ ! -r "$key_file" ]; then
  printf 'LiteLLM key not found or unreadable: %s\n' "$key_file" >&2
  exit 1
fi

key="$(tr -d '\r\n' < "$key_file")"
if [ -z "$key" ]; then
  printf 'LiteLLM key file is empty: %s\n' "$key_file" >&2
  exit 1
fi

printf '%s\n' "$key"
```

- [ ] **Step 4: Make both scripts executable in git**

```bash
chmod 755 configs/litellm/run-proxy.sh configs/litellm/key-helper.sh
git add configs/litellm/
git ls-files -s configs/litellm/ | cat
```
Expected: both scripts show mode `100755`; `config.yaml` shows `100644`.

- [ ] **Step 5: Verify the launcher end to end on a throwaway port**

```bash
set -u
tmp=$(mktemp -d); mkdir -p "$tmp/secrets"
cp ~/.config/secrets/tokenharbor.key ~/.config/secrets/milionseek.key "$tmp/secrets/"
openssl rand -hex 32 > "$tmp/secrets/litellm.key"
chmod 600 "$tmp/secrets/"*.key
LITELLM_SECRETS_DIR="$tmp/secrets" LITELLM_PORT=8799 \
  nohup configs/litellm/run-proxy.sh > "$tmp/run.log" 2>&1 &
for i in $(seq 1 60); do sleep 1; ss -lnt 2>/dev/null | grep -q ':8799' && break; done
echo "liveliness: $(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:8799/health/liveliness)"
echo "bearer: $(curl -s -m 60 -o /dev/null -w '%{http_code}' http://127.0.0.1:8799/v1/messages \
  -H 'content-type: application/json' -H "Authorization: Bearer $(cat "$tmp/secrets/litellm.key")" \
  -H 'anthropic-version: 2023-06-01' \
  -d '{"model":"claude-100milionseek","max_tokens":16,"messages":[{"role":"user","content":"say OK"}]}')"
echo "cost-map fetch: $(grep -ci 'raw.githubusercontent' "$tmp/run.log")"
pkill -f "port 8799"; sleep 2; rm -rf "$tmp"
```
Expected: `liveliness: 200`, `bearer: 200`, `cost-map fetch: 0`, and the process gone afterwards.

- [ ] **Step 6: Commit**

```bash
git add configs/litellm/
git commit -m "feat(litellm): add proxy config, launcher and local key helper"
```

---

### Task 6: The unit file

**Files:**
- Add: `configs/litellm/litellm-proxy.service`

- [ ] **Step 1: Write the unit**

```ini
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

Only directives that measurably apply in a **user** unit are present. `ProtectHome` and `PrivateTmp` are no-ops here (measured: home still listed 83 entries, a host `/tmp` marker stayed visible), so they are omitted rather than faked. `StartLimitBurst=5` turns a missing key into one reported failure instead of an endless 2 s restart loop.

- [ ] **Step 2: Verify it parses**

```bash
systemd-analyze --user verify configs/litellm/litellm-proxy.service 2>&1 | head -5 || true
grep -c . configs/litellm/litellm-proxy.service
```
`systemd-analyze verify` complains about the missing `ExecStart` target path only if the file is not linked yet; any output naming `litellm-proxy.service` and no other error is acceptable. The structural check is that the file has all three sections:

```bash
grep -E '^\[(Unit|Service|Install)\]$' configs/litellm/litellm-proxy.service
```
Expected: `[Unit]`, `[Service]`, `[Install]`.

- [ ] **Step 3: Commit**

```bash
git add configs/litellm/litellm-proxy.service
git commit -m "feat(litellm): add the boot-time proxy unit"
```

---

### Task 7: `scripts/install-litellm-proxy`

**Files:**
- Add: `scripts/install-litellm-proxy` (mode `100755`)
- Delete: `scripts/install-claude-proxy`

**Interfaces:**
- Consumes: the unit at `~/.config/systemd/user/litellm-proxy.service` (linked by `manifest/links.tsv`, Task 9).
- Produces: flags `--dry-run`, `--no-linger`, `-h`. Idempotent: safe on every bootstrap. Exit 0 only when the service is active, `/health/liveliness` answered and one authenticated `/v1/messages` call returned `200`.

- [ ] **Step 1: Write the installer**

Behaviour, in this order, each step idempotent:

1. Parse `--dry-run`, `--no-linger`, `-h|--help`; unknown flag → usage on stderr, exit 2. `run()` prints `+ cmd` and returns 0 in dry-run (same shape as `install-claude-proxy`).
2. `systemctl --user show-environment` must work, else `install-litellm-proxy: user systemd is not available`, exit 1.
3. Unit must exist at `$HOME/.config/systemd/user/litellm-proxy.service`, else print `Run bootstrap.sh --links first.`, exit 1 (keeps `--services`-alone usable).
4. Generate `$HOME/.config/secrets/litellm.key` when missing or empty: `mktemp` inside `$HOME/.config/secrets`, `openssl rand -hex 32 > tmp`, `chmod 600 tmp`, `mv -f tmp litellm.key`. In dry-run print the command instead. Never print the value.
5. Remove the old proxy: `systemctl --user disable --now tokenharbor-claude-proxy.service` (ignore "not loaded"), `rm -f ~/.config/systemd/user/tokenharbor-claude-proxy.service ~/.config/tokenharbor/claude-proxy.py`, then `systemctl --user daemon-reload` and `systemctl --user reset-failed tokenharbor-claude-proxy.service 2>/dev/null || true`. Stop it **before** the new unit binds 8787.
6. Point Claude Desktop's helper at the new file, with a Python heredoc: for each `~/.config/Claude-3p/configLibrary/*.json` that is a JSON object containing `inferenceCredentialHelper`, if the value differs from `$HOME/.config/litellm/key-helper.sh`, copy to `<name>.bak.<YYYYmmdd-HHMMSS>`, `chmod 600` the backup, write the new JSON via `tempfile.mkstemp` in the same directory + `os.replace`, preserving the original mode. Print one line per changed file; print nothing when already correct; skip the step entirely when the directory is absent. Never touch any other field.
7. `systemctl --user daemon-reload`, `enable litellm-proxy.service`, `restart litellm-proxy.service`.
8. Best-effort `loginctl enable-linger "$USER"` with a 10 s timeout unless `--no-linger`; warn, never fail.
9. Dry-run ends here with `install-litellm-proxy: dry-run complete`.
10. Health: loop up to 60 s at 1 s intervals — fail fast with the journal hint when `systemctl --user is-active litellm-proxy.service` reports `failed`/`inactive` after a restart attempt; succeed when `GET http://127.0.0.1:8787/health/liveliness` returns 200. `/health/liveliness` is unauthenticated in LiteLLM 1.112.1 (`health_endpoints/_health_endpoints.py:2468`), which is why it is used for liveness.
11. Then one authenticated call: `POST /v1/messages` with `x-api-key: <litellm.key>` (read from the file, never echoed), `model: claude-100milionseek`, `max_tokens: 16`; require `200`, print `[ ok ] proxy answers on 127.0.0.1:8787`.
12. Any failure prints the failing step, `journalctl --user -u litellm-proxy -n 40` hint, exit 1.

- [ ] **Step 2: Make it executable and delete the old installer**

```bash
chmod 755 scripts/install-litellm-proxy
git rm -q scripts/install-claude-proxy
git ls-files -s scripts/install-litellm-proxy | cat
```
Expected: mode `100755`.

- [ ] **Step 3: Verify the flag surface and the "unit not linked" guard**

```bash
scripts/install-litellm-proxy --help; echo "help exit=$?"
scripts/install-litellm-proxy --nope 2>&1 | head -2; echo "bad flag exit=$?"
```
Expected: usage text, `help exit=0`; `install-litellm-proxy: unknown flag: --nope`, `bad flag exit=2`.

```bash
scripts/install-litellm-proxy --dry-run; echo "dry-run exit=$?"
```
Before the unit is linked (Task 12) this prints `Run bootstrap.sh --links first.` and exits 1 — that is the guard working, not a failure.

- [ ] **Step 4: Verify dry-run changes nothing**

```bash
before=$(ls -a ~/.config/secrets | sort | md5sum)
scripts/install-litellm-proxy --dry-run >/dev/null 2>&1 || true
after=$(ls -a ~/.config/secrets | sort | md5sum)
[ "$before" = "$after" ] && echo "secrets unchanged" || echo "DRY-RUN WROTE SOMETHING"
```
Expected: `secrets unchanged`.

- [ ] **Step 5: Commit**

```bash
git add scripts/install-litellm-proxy
git commit -m "feat(litellm): replace the Claude proxy installer"
```

---

### Task 8: Bootstrap wiring

**Files:**
- Modify: `bootstrap.sh` (`step_services` at :207, `--services` help at :52)

- [ ] **Step 1: Point `step_services` at the new installer**

```bash
step_services() {
  local script="$REPO_ROOT/scripts/install-litellm-proxy"
  if [ ! -x "$script" ]; then
    log_err "missing executable: $script"
    return 1
  fi
  if [ "$DRY_RUN" = 1 ]; then
    "$script" --dry-run
  else
    "$script"
  fi
}
```

The missing-executable hard failure is kept on purpose: a broken checkout must not silently skip the proxy.

- [ ] **Step 2: Update the help text**

```bash
  --services       Run only the Claude proxy user-service step
```

- [ ] **Step 3: Verify**

```bash
bash -n bootstrap.sh && echo "syntax ok"
bash bootstrap.sh --help | grep -- --services
grep -n "install-litellm-proxy" bootstrap.sh
```
Expected: `syntax ok`, the help line above, and one `install-litellm-proxy` reference.

- [ ] **Step 4: Commit**

```bash
git add bootstrap.sh
git commit -m "refactor(bootstrap): install the LiteLLM proxy service"
```

---

### Task 9: Manifest rows

**Files:**
- Modify: `manifest/links.tsv` (Token Harbor block, :16-25)
- Modify: `manifest/secrets.tsv`
- Modify: `manifest/packages.tsv`

- [ ] **Step 1: Replace the two proxy rows with the LiteLLM block**

Delete these two lines:

```
configs/tokenharbor/claude-proxy.py	~/.config/tokenharbor/claude-proxy.py
configs/tokenharbor/tokenharbor-claude-proxy.service	~/.config/systemd/user/tokenharbor-claude-proxy.service
```

Add, after `configs/tokenharbor/claude-settings.json`:

```
configs/litellm/config.yaml	~/.config/litellm/config.yaml
configs/litellm/run-proxy.sh	~/.config/litellm/run-proxy.sh
configs/litellm/key-helper.sh	~/.config/litellm/key-helper.sh
configs/litellm/litellm-proxy.service	~/.config/systemd/user/litellm-proxy.service
```

- [ ] **Step 2: Add the secret**

Append to `manifest/secrets.tsv`:

```
~/.config/secrets/litellm.key	LiteLLM proxy master key (local only, generated by install-litellm-proxy)
```

- [ ] **Step 3: Add the packages**

Append to `manifest/packages.tsv` (keep the six tab-separated columns; `-` for empty):

```
pipx	command -v pipx	sudo apt-get install -y pipx	-	apt	-
litellm	command -v litellm	pipx install litellm==1.112.1	-	custom	-
```

`litellm` is pinned: a proxy upgrade is a deliberate act, and 1.112.1 is the version the design was verified against.

- [ ] **Step 4: Verify the manifests parse**

```bash
awk -F'\t' 'NF<2 {print FILENAME":"FNR": too few fields"}' manifest/links.tsv manifest/secrets.tsv
awk -F'\t' 'NF!=6 {print FILENAME":"FNR": expected 6 fields, got "NF}' manifest/packages.tsv
grep -n "litellm" manifest/*.tsv
```
Expected: no field-count output (comments in `packages.tsv` start with `#` and are skipped by `pkg_apply_manifest`, so allow them by checking only non-comment rows — if a comment trips the check, verify it is a `#` line and move on), and six `litellm`/`pipx` rows across the three manifests.

- [ ] **Step 5: Commit**

```bash
git add manifest/links.tsv manifest/secrets.tsv manifest/packages.tsv
git commit -m "feat(manifest): link and package the LiteLLM proxy"
```

---

### Task 10: Delete the old proxy and fix every reference

**Files:**
- Delete: `configs/tokenharbor/claude-proxy.py`
- Delete: `configs/tokenharbor/tokenharbor-claude-proxy.service`
- Modify: `README.md:430-446`, `configs/tokenharbor/README.md:27-31,121-173,199-202`, `bin/hdf:52,74`
- Modify: `docs/superpowers/specs/2026-12-03-multi-provider-and-proxy-autostart-design.md`, `docs/superpowers/plans/2026-12-02-hassan-dot-files-core.md`, `docs/superpowers/specs/2026-12-02-hassan-dot-files-design.md`

- [ ] **Step 1: Delete the proxy files**

```bash
git rm -q configs/tokenharbor/claude-proxy.py configs/tokenharbor/tokenharbor-claude-proxy.service
```

- [ ] **Step 2: Rewrite the README section**

`README.md` `## Claude Desktop proxy` becomes a `## LiteLLM proxy` section: what it serves (Desktop `claude-sonnet-5`, Claude Code `claude-100milionseek`), that it starts at boot, `bash bootstrap.sh --services`, `scripts/install-litellm-proxy`, health at `http://127.0.0.1:8787/health/liveliness`, and `systemctl --user status litellm-proxy.service` / `journalctl --user -u litellm-proxy.service -f` for inspection. State that the Desktop 3P config's `inferenceCredentialHelper` is set by the installer, backed up first.

- [ ] **Step 3: Rewrite the Token Harbor README proxy section**

`configs/tokenharbor/README.md`: the "Claude Desktop alias proxy" mention at :27-31 becomes "the LiteLLM proxy (see the repo README)". Section 5 (`:121-173`) keeps the Desktop 3P steps but changes the helper to `~/.config/litellm/key-helper.sh` and the unit name to `litellm-proxy.service`, and points at `scripts/install-litellm-proxy`. The uninstall list at :199-202 replaces the old unit/`claude-proxy.py` lines with `litellm-proxy.service`, `~/.config/litellm/`, and `~/.config/secrets/litellm.key`.

- [ ] **Step 4: Update the `hdf` menu**

`bin/hdf:52`: `services 'Install and start the LiteLLM proxy'`; `:74`: `'Install, enable and start the LiteLLM proxy?'`.

- [ ] **Step 5: Mark the superseded docs**

Add one line under the existing header of each, without rewriting the body:

```
Status: superseded by docs/superpowers/specs/2026-12-17-litellm-proxy-for-claude-design.md
```

to `docs/superpowers/specs/2026-12-03-multi-provider-and-proxy-autostart-design.md`, `docs/superpowers/specs/2026-12-02-hassan-dot-files-design.md` and `docs/superpowers/plans/2026-12-02-hassan-dot-files-core.md`.

- [ ] **Step 6: Verify nothing live still points at the old names**

```bash
git grep -n "claude-proxy\.py\|tokenharbor-claude-proxy\|install-claude-proxy" -- . ':!docs/superpowers/specs/2026-12-02*' ':!docs/superpowers/specs/2026-12-03*' ':!docs/superpowers/plans/2026-12-02*' ':!docs/superpowers/specs/2026-12-17*' || echo "only historical docs mention it"
bash -n bin/hdf && echo "hdf syntax ok"
```
Expected: `only historical docs mention it` (the superseded docs keep their historical text on purpose) and `hdf syntax ok`.

- [ ] **Step 7: Commit**

```bash
git add -A configs/tokenharbor README.md bin/hdf docs
git commit -m "refactor(tokenharbor): delete the old 8787 alias proxy"
```

---

### Task 11: Carry the `rebuild_manifest` legacy-row fix, then regenerate `links.tsv`

**Files:**
- Modify: `scripts/providers` (`owned_command` at :61, `rebuild_manifest` at :69, import at :16)
- Modify: `manifest/links.tsv` (generated block only)

**Why this is in this plan:** `rebuild_manifest` on this branch's base (`8dd8dfe`) decides which hand-written rows to drop with `owned_command`, which consults `desired_commands`. That function deliberately also lists the legacy commands (`provider-switch`, `openai-codex`, `official-agent`, `official-all`), so **any** sync on this base silently deletes those four rows from `manifest/links.tsv` — measured: `removed: 4`. The fix already exists on `feat/orcarouter-provider` as `c3bb41f` (`fix(providers): keep legacy command rows when sync rebuilds the manifest`). This plan does **not** merge that branch (it carries unrelated catalog/README changes); it carries the one hunk, noting the shared provenance. If `feat/orcarouter-provider` merges first, this task becomes a no-op and the diff check below will show it.

- [ ] **Step 1: Remove `owned_command` and compare against generated rows**

Delete `owned_command` (`scripts/providers:61-65`) and drop `OFFICIAL_AGENTS` from the `from provider_catalog import (...)` list if it is now unused (`scripts/providers:16`). In `rebuild_manifest`, replace `kept, removed, existing = [], [], set(text.splitlines())` with:

```python
    kept, removed, existing = [], [], set(text.splitlines())
    # Only rows this function would regenerate may be dropped. `desired_commands`
    # also lists the hand-written legacy commands so that `prune_links` keeps
    # their live symlinks; using it here would delete them from the manifest.
    generated = {target.rsplit("/", 1)[-1] for _, target in link_rows(providers)}
```

and change the drop condition:

```python
        if target and (name in generated or (
            source in SWITCHER_SOURCES and name not in LEGACY_COMMANDS
        )):
```

- [ ] **Step 2: Preview — nothing stale should be removed**

```bash
python3 scripts/providers sync --dry-run
```
Expected: `Would add 1 provider command row(s)` and **no** `Would remove stale row:` lines. If four `Would remove stale row` lines still appear, the fix is incomplete — stop and redo Step 1.

- [ ] **Step 3: Apply, without running `bootstrap.sh --links`**

`sync --apply` would run `bootstrap.sh --links`, which repoints every live symlink at the worktree. Write the file directly instead:

```bash
python3 - <<'PY'
import runpy, sys
sys.path.insert(0, "lib")
import provider_catalog as p
# `scripts/providers` has no .py suffix, so importlib refuses it; runpy does not.
mod = runpy.run_path("scripts/providers", run_name="not_main")
providers = p.load_catalog()
old = mod["LINKS"].read_text()
new, added, removed = mod["rebuild_manifest"](old, providers)
mod["atomic_write"](mod["LINKS"], new, backup=True)
print("added:", len(added), "removed:", len(removed))
PY
git diff --stat manifest/links.tsv
```
Expected: `added: 1 removed: 0`, and `git diff` shows only the `milionseek-claude` row added inside the generated block plus the four legacy rows still present.

- [ ] **Step 4: Verify the row and the legacy rows survived**

```bash
grep -c "generated provider commands" manifest/links.tsv
grep -n "milionseek-claude" manifest/links.tsv
grep -c "~/.local/bin/\(provider-switch\|openai-codex\|official-all\|official-agent\)$" manifest/links.tsv
```
Expected: `2`, one `milionseek-claude` row pointing at `configs/provider-switch/bin/provider-switch`, and `4` legacy rows intact (lines 33-36).

- [ ] **Step 5: Commit**

```bash
git add scripts/providers manifest/links.tsv
git commit -m "fix(providers): keep legacy command rows when sync rebuilds the manifest"
git add manifest/links.tsv
git commit -m "chore(providers): regenerate command links for milionseek-claude"
```

(Two commits: the fix is reviewable on its own, the manifest row is generated.)

---

---

### Task 12: Make it live and verify all thirteen spec checks

**Files:** none (machine state only). Do not run `bootstrap.sh --links` from the worktree.

- [ ] **Step 1: Link only the four LiteLLM targets**

```bash
set -u
. lib/log.sh; . lib/link.sh
export REPO_ROOT="$PWD"
link_apply "$PWD/configs/litellm/config.yaml" "$HOME/.config/litellm/config.yaml"
link_apply "$PWD/configs/litellm/run-proxy.sh" "$HOME/.config/litellm/run-proxy.sh"
link_apply "$PWD/configs/litellm/key-helper.sh" "$HOME/.config/litellm/key-helper.sh"
link_apply "$PWD/configs/litellm/litellm-proxy.service" "$HOME/.config/systemd/user/litellm-proxy.service"
ls -l ~/.config/litellm ~/.config/systemd/user/litellm-proxy.service
```

- [ ] **Step 2: Install**

```bash
scripts/install-litellm-proxy
```
Expected: key generated (or reused), old unit stopped and its two symlinks removed, Desktop helper updated once, `[ ok ]` lines, and `proxy answers on 127.0.0.1:8787`.

- [ ] **Step 3: Run the spec's verification list**

None of these commands put the key in `argv`: a shell loop with `curl -H "x-api-key: $K"` puts it in `ps` output (measured: the key is visible in `ps -eo args`, and `-H @file`/`-K -` hide it but add a temp file). The HTTP checks read the key from the file inside Python; the leak checks grep **from the key file** (`-f`), so the pattern is never a command-line argument.

```bash
set -u
echo "1  active/enabled: $(systemctl --user is-active litellm-proxy) / $(systemctl --user is-enabled litellm-proxy)"
echo "2  bind: $(ss -lnt | grep ':8787' | awk '{print $4}')"
python3 - <<'PY'
import json, urllib.error, urllib.request
from pathlib import Path
key = (Path.home() / ".config/secrets/litellm.key").read_text().strip()
base = "http://127.0.0.1:8787"
def code(path, headers=None, body=None, timeout=90):
    req = urllib.request.Request(base + path, data=body, headers=headers or {})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status
    except urllib.error.HTTPError as e:
        return e.code
def body(model):
    return json.dumps({"model": model, "max_tokens": 16,
        "messages": [{"role": "user", "content": "say OK"}]}).encode()
common = {"content-type": "application/json", "anthropic-version": "2023-06-01"}
print("3  liveliness:", code("/health/liveliness", timeout=5))
print("4  x-api-key :", code("/v1/messages", {**common, "x-api-key": key}, body("claude-100milionseek")))
print("5  bearer    :", code("/v1/messages", {**common, "authorization": "Bearer " + key}, body("claude-sonnet-5")))
print("6  wrong key :", code("/v1/messages", {**common, "x-api-key": "nope"}, body("claude-100milionseek"), timeout=15))
PY
echo "7  key in ps: $(ps -o args= -C litellm | grep -cFf ~/.config/secrets/litellm.key || true) / in journal: $(journalctl --user -u litellm-proxy --no-pager 2>/dev/null | grep -cFf ~/.config/secrets/litellm.key || true)"
cmp -s <(~/.config/litellm/key-helper.sh) ~/.config/secrets/litellm.key && echo "9  local helper == litellm.key"
cmp -s <(~/.config/litellm/key-helper.sh) ~/.config/secrets/tokenharbor.key || echo "9  local helper != tokenharbor.key"
cmp -s <(~/.config/tokenharbor/key-helper.sh) ~/.config/secrets/tokenharbor.key && echo "9  upstream helper still == tokenharbor.key"
echo "10 old unit: $(systemctl --user status tokenharbor-claude-proxy 2>&1 | head -1)"
echo "12 old links gone: $(ls ~/.config/systemd/user/tokenharbor-claude-proxy.service ~/.config/tokenharbor/claude-proxy.py 2>&1 | grep -c 'No such file')"
echo "13 port owner: $(ss -lntp 2>/dev/null | grep ':8787' | grep -o 'litellm\|python3' | head -1)"
command grep -o '"inferenceCredentialHelper": *"[^"]*"' ~/.config/Claude-3p/configLibrary/*.json
```
Expected: `active / enabled`, `127.0.0.1:8787`, `200`, `200`, `200`, `401`, `0 / 0`, all three `9` lines printed (local helper = `litellm.key`, differs from `tokenharbor.key`, upstream helper still = `tokenharbor.key`), `Unit tokenharbor-claude-proxy.service could not be found.` (or `inactive`), `2`, `litellm`, and the helper path ending in `/.config/litellm/key-helper.sh`.

(`command grep` avoids a shell where `grep` is aliased to `grep --color`; both fine here.)

- [ ] **Step 4: Claude Code through the proxy**

```bash
ANTHROPIC_BASE_URL=http://127.0.0.1:8787 \
ANTHROPIC_AUTH_TOKEN="$(cat ~/.config/secrets/litellm.key)" \
ANTHROPIC_MODEL=claude-100milionseek \
claude -p "Reply with exactly: PROXY_OK" 2>&1 | tail -3
```
Expected: `PROXY_OK` (a `claude-code:unrecognized_model` warning may appear; it is cosmetic and recorded in the spec).

Tool use, streaming and edits were already proven by hand against the same binary and config; if a deeper check is wanted:

```bash
cd "$(mktemp -d)" && printf 'a\n' > f.txt
ANTHROPIC_BASE_URL=http://127.0.0.1:8787 ANTHROPIC_AUTH_TOKEN="$(cat ~/.config/secrets/litellm.key)" \
ANTHROPIC_MODEL=claude-100milionseek \
claude -p "Read f.txt then rewrite it as b" --allowedTools Read Write 2>&1 | tail -3
cat f.txt
```
Expected: `b`.

- [ ] **Step 5: Restart survival**

```bash
systemctl --user restart litellm-proxy
for i in $(seq 1 60); do sleep 1; [ "$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://127.0.0.1:8787/health/liveliness)" = 200 ] && { echo "back after ${i}s"; break; }; done
systemctl --user is-active litellm-proxy
```
Expected: `back after Ns` with `N` around 13–20, then `active`. `enable` + existing linger mean the same happens at boot.

- [ ] **Step 6: Confirm no repo drift was caused by the live test**

```bash
git status --short
```
Expected: clean (the live test wrote `~/.config/`, not the repo). If `configs/agents/claude/settings.json` changed, a `provider-switch` ran against the tracked file — revert it with `git checkout --` and re-run Step 4 with env vars only.

---

### Task 13: Push and open the pull request

- [ ] **Step 1: Review the full diff**

```bash
git log --oneline main..HEAD
git diff --stat main..HEAD
```
Expected: the design doc, `lib/provider_catalog.py`, `provider-switch`, `scripts/providers`, `providers/catalog.toml`, `configs/litellm/*`, `scripts/install-litellm-proxy` (added) and `scripts/install-claude-proxy` (deleted), `bootstrap.sh`, the three manifests, both READMEs, `bin/hdf`, two deleted proxy files, and three superseded-doc headers.

- [ ] **Step 2: Push**

```bash
git push -u origin feat/claude-agent-parity
```
`gh` cannot reach the API from this shell (`api.github.com` lookup timed out even though `curl` works), so push with git and open the PR in the browser or retry `gh pr create` in a shell where it is authenticated:

```bash
gh pr create --base main --head feat/claude-agent-parity \
  --title "LiteLLM proxy for Claude Code and Claude Desktop" \
  --body "Replaces the hand-written 8787 alias proxy with one boot-time LiteLLM service.

- Claude Desktop: \`claude-sonnet-5\` -> Token Harbor (alias, URL and bearer scheme unchanged; only \`inferenceCredentialHelper\` is repointed, backed up first).
- Claude Code: \`claude-100milionseek\` -> 100MilionSeek via \`openai/chat_completions/\`.
- New local master key \`~/.config/secrets/litellm.key\`; upstream keys are never the proxy password.
- \`claude_key_file\` catalog field so \`apiKeyHelper\` returns the local token.
- Old proxy, unit, installer and links deleted; the installer removes the dangling symlinks the link engine does not prune.
- \`LITELLM_LOCAL_MODEL_COST_MAP=True\` cuts startup from 22s to 13s.

Design: docs/superpowers/specs/2026-12-17-litellm-proxy-for-claude-design.md
Verified: active+enabled unit, 127.0.0.1:8787 bind, liveliness 200, x-api-key 200, bearer 200, wrong key 401, key absent from ps/journal, claude -p PROXY_OK, restart recovery."
```

- [ ] **Step 3: Report the PR link and the one thing that is not reproducible from the PR**

Merging changes `main`. The live machine currently points `~/.config/litellm/*` and the unit at the **worktree** (Task 12). After merge, run once from the main checkout so the live links follow `main`:

```bash
cd ~/Desktop/coding/hassan-dotfiles && git checkout main && git pull
bash bootstrap.sh --links && bash bootstrap.sh --services
```
Expected: `ok` lines for the four litellm targets resolving into `~/Desktop/coding/hassan-dotfiles`, and the service still active. Report this as a required post-merge step, not as something already done.

---

## Self-review

**Spec coverage.** Every goal maps to a task: boot-time unit (6, 12), one Desktop field change (7 step 6, 12 step 3), `milionseek-claude` with tools (4, 12 step 4), old proxy gone from repo and machine (10, 7 step 5, 12 step 3), fresh-machine reproduction (8, 9, 10), no upstream key as proxy password (5, 9). Every non-goal is respected: no agent outside Claude Desktop/Code is touched.

**Ordering hazards made explicit.** The catalog field and its consumers land together (Tasks 2-4) because `provider-switch` validates at import. The old unit is stopped before the new one binds 8787 (Task 7 step 5). Dangling symlinks are removed by the installer, because `link_apply_manifest` never prunes (verified in `lib/link.sh:196-234`). `sync --apply` is deliberately **not** used in Task 11, because it would run `bootstrap.sh --links` against the worktree.

**Deliberate deviations from the spec.** The spec says ~20 s startup; adding `LITELLM_LOCAL_MODEL_COST_MAP=True` was measured at 13 s and is now part of the launcher — the spec's startup figure is pessimistic, not contradicted. The spec's `--services`-alone path still prints `Run bootstrap.sh --links first.`, preserved in Task 7 step 3.

**Known limitations carried, not hidden.** `claude-code:unrecognized_model` on `claude-100milionseek`; `/v1/messages/count_tokens` 404; the master key also opens LiteLLM's admin endpoints; `ProtectHome`/`PrivateTmp` are no-ops in user units, so they are absent from the unit rather than pretended.
