# Oracle VM Control Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `oracle open|close|restart desktop|terminal|ledger|all`, plus `oracle status` and `oracle logs`, driving the Oracle VM's systemd units and tmux workspace from one manifest.

**Architecture:** `manifest/oracle.tsv` maps target → resource. `scripts/oracle` (bash) reads it, resolves a reachable host from `~/.config/hdf/oracle.conf`, and runs `systemctl`/`tmux` over SSH with `sudo -n`. It is linked into `~/.local/bin/oracle` by the existing links manifest, so `git pull` updates the live command. `bootstrap.sh --oracle` writes the config and probes reachability.

**Tech Stack:** Bash 5, `lib/log.sh` (`log_info/ok/warn/err`, `die`, `run` with `DRY_RUN`), TSV manifests, `ssh`, `systemctl`, `tmux`, `ufw`, whiptail (for the `hdf` entry), Python 3 stdlib (for the provider catalog step).

**Spec:** `docs/superpowers/specs/2026-12-06-oracle-vm-control-design.md`

## Global Constraints

- Work on branch `feat/oracle-vm-control`. Never commit to `main`.
- `oracle` is one command with subcommands. Never create an `open` or `close` command — `/usr/bin/open` is `xdg-open` and Nushell has a builtin `open`.
- Protected units, never in any manifest row and never passed to `systemctl`: `tailscaled`, `fail2ban`, `ssh`, `sshd`, `ufw`. The script refuses them and exits before touching anything.
- `close` = `systemctl disable --now`; `open` = `systemctl enable --now`. Never `mask`.
- `close` must not delete UFW rules and must not touch port 22 or the `tailscale0` mesh rule.
- Every remote invocation uses `ssh -o BatchMode=yes -o ConnectTimeout=$ORACLE_TIMEOUT` and `sudo -n`. A `sudo -n` failure is reported as `sudo requires a password on the VM` with exit 1, and no further units are touched.
- `DRY_RUN=1` prints every remote command and executes nothing; exit 0.
- No new packages. No test framework: this repo has none and `AGENTS.md` makes testing opt-in — every task verifies by running the real command, including `DRY_RUN=1` and a live VM check where stated.
- Never print, log or commit a key value or the contents of `~/.config/hdf/oracle.conf` beyond non-secret fields.
- Existing behaviour of `bootstrap.sh`, `bin/hdf` and `scripts/providers` must not regress: after every task, `bash bootstrap.sh --dry-run --no-update` still exits 0.

## Review Focus

1. **Unreachable VM** — laptop offline, tailnet down, or wrong host: `oracle open desktop` must print which host was tried and exit 1 in under ~2× `ORACLE_TIMEOUT`, never hang and never half-apply.
2. **Partial systemctl failure** — one unit in a group fails: the rest still run, and the exit code plus summary name the failed unit.
3. **`close all` then `open all`** — round trip must bring every unit in the group back to `active` and `enabled` (not just `active`), and re-add the 6080/8000 tailnet rules. `open` is defined as "enable the whole group" (spec: Semantics), so a unit that was disabled before `close` is enabled by `open`; nothing is silently omitted.
4. **Protected unit in the manifest** — a hand-edited `manifest/oracle.tsv` naming `tailscaled` or `ssh` must abort before any command runs.
5. **Missing config file** — `oracle status` on a machine where `bootstrap.sh --oracle` never ran must say so and exit 1 with the exact command to fix it, not fall through to an empty host.

---

## File Structure

| Path | Responsibility |
|---|---|
| `manifest/oracle.tsv` (new) | Target → resource map: `target<TAB>kind<TAB>name`. |
| `scripts/oracle` (new) | The CLI: argument parsing, config load, host resolution, manifest validation, action dispatch. |
| `manifest/links.tsv` (modify) | One row linking `scripts/oracle` → `~/.local/bin/oracle`. |
| `bootstrap.sh` (modify) | `--oracle` flag, `step_oracle`, usage line, main dispatch. |
| `bin/hdf` (modify) | `oracle` menu entry. |
| `README.md` (modify) | "Oracle VM" section. |
| `providers/catalog.toml` (modify) | `[providers.milionseek]`. |
| `manifest/secrets.tsv` (modify) | `~/.config/secrets/milionseek.key` row (written by `providers add`). |

---

### Task 1: Manifest and the read-only half of the CLI

Delivers `oracle status`, `oracle logs`, `--help`, and the validation that every later task depends on. Read-only, so it is safe to run against the live VM while building.

**Files:**
- Create: `manifest/oracle.tsv`
- Create: `scripts/oracle`
- Test: run it against the live VM

**Interfaces:**
- Consumes: `lib/log.sh` → `log_info`, `log_ok`, `log_warn`, `log_err`, `die`, `run`.
- Produces: `scripts/oracle` exposing `main`, `load_config`, `resolve_host`, `load_manifest`, `target_resources`, `ssh_run`. Later tasks add `do_open`, `do_close`, `do_restart` and call `ssh_run` — signature `ssh_run CMD_STRING` running `$SSH_HOST` with the resolved options and returning its exit status.

- [ ] **Step 1: Create `manifest/oracle.tsv`**

```
# oracle: target<TAB>kind<TAB>name
# kind is `unit` (systemd) or `session` (tmux). Order within a target is start
# order; close runs the same rows in reverse. `all` is computed, never listed.
# Protected units (tailscaled, fail2ban, ssh, sshd, ufw) must never appear here.
desktop	unit	mt5-xvfb
desktop	unit	desktop-session
desktop	unit	mt5-vnc
desktop	unit	mt5-novnc
desktop	unit	mt5-terminal
terminal	session	oracle
ledger	unit	market-ledger
```

- [ ] **Step 2: Create `scripts/oracle` with parsing, config, and validation only**

`#!/usr/bin/env bash`, `set -euo pipefail`. Structure:

- `ROOT` from `readlink -f "${BASH_SOURCE[0]}"`/.. ; `MANIFEST="$ROOT/manifest/oracle.tsv"`; `CONFIG="${HDF_ORACLE_CONFIG:-$HOME/.config/hdf/oracle.conf}"`.
- `. "$ROOT/lib/log.sh"` when it exists, else define the five functions inline as no-ops on `log_ok`/`log_info`.
- `usage()` — the exact command list from the spec, plus `--yes`, `--dry-run`, `-n N`, `-f`.
- `load_config()` — source `$CONFIG` if readable; then apply defaults for anything unset: `ORACLE_HOST`, `ORACLE_IDENTITY=$HOME/Desktop/private-key.key`, `ORACLE_FALLBACK_IP=''`, `ORACLE_TIMEOUT=15`, `ORACLE_TMUX_SESSION=oracle`. If `$CONFIG` is missing, `die "no oracle config at $CONFIG — run: bash $ROOT/bootstrap.sh --oracle"`.
- `PROTECTED=" tailscaled fail2ban ssh sshd ufw "`; `load_manifest()` reads `$MANIFEST`, skips `#`/blank, splits on TAB into `kind`/`name`/`target`, and `die`s on: wrong field count, `kind` not in `unit|session`, `target` equal to `all`, a `unit` name in `$PROTECTED`, or a duplicate `target/kind/name` triple. Populates two parallel arrays `M_TARGET[]`, `M_KIND[]`, `M_NAME[]` preserving file order.
- `target_resources TARGET` — prints `kind<TAB>name` for matching rows; for `all` prints `desktop`, `terminal`, `ledger` in that order; `die "unknown target: $TARGET"` when nothing matches.
- `resolve_host()` — tries `ORACLE_HOST` then `ORACLE_FALLBACK_IP` with `ssh -i "$ORACLE_IDENTITY" -o BatchMode=yes -o ConnectTimeout="$ORACLE_TIMEOUT" "$candidate" true 2>/dev/null`; sets `SSH_HOST` to the first that succeeds, else `die "cannot reach the VM: tried <list>"`.
- `ssh_run() { ssh -i "$ORACLE_IDENTITY" -o BatchMode=yes -o ConnectTimeout="$ORACLE_TIMEOUT" "$SSH_HOST" "$1"; }`
- `do_status()` — for each resource print a row. Units: `ssh_run "systemctl is-active $u 2>&1; systemctl is-enabled $u 2>&1"` and format as `unit  active  enabled`. Sessions: `ssh_run "tmux has-session -t $s 2>/dev/null && echo running || echo stopped"`.
- `do_logs TARGET` — per unit `ssh_run "journalctl -u $u -n ${LINES:-50} --no-pager"` prefixed with `== $u ==`.
- `main()` — `status [target]`, `logs <target>`, `-h|--help`; anything else prints usage and exits 2. No subcommand → usage, exit 2.

- [ ] **Step 3: Make it executable and check the parser rejects bad input**

```bash
chmod +x scripts/oracle
bash -n scripts/oracle            # syntax only, expect silence
./scripts/oracle                  # expect usage on stderr, exit 2
./scripts/oracle bogus desktop    # expect usage, exit 2
./scripts/oracle status nosuch    # expect "unknown target: nosuch", exit 1
```

- [ ] **Step 4: Verify protected-unit refusal**

Temporarily append `evil	unit	tailscaled` to `manifest/oracle.tsv`, run `./scripts/oracle status desktop`, confirm it dies with a message naming `tailscaled` before any SSH attempt, then remove the line and confirm `git diff --stat manifest/oracle.tsv` is empty.

- [ ] **Step 5: Run `status` against the live VM**

Write `~/.config/hdf/oracle.conf` by hand for now:

```sh
ORACLE_HOST=hassan-cloud-system
ORACLE_IDENTITY=$HOME/Desktop/private-key.key
ORACLE_FALLBACK_IP=140.245.37.253
ORACLE_TIMEOUT=15
ORACLE_TMUX_SESSION=oracle
```

Run `./scripts/oracle status` and `./scripts/oracle status terminal`. Expected: one line per manifest row, `mt5-xvfb … active enabled`, `terminal … stopped`. Then `./scripts/oracle logs ledger -n 5` shows the last five journal lines. Confirm the output of `ORACLE_HOST=10.255.255.1 ./scripts/oracle status` is `cannot reach the VM` with exit 1 and returns within about 30 seconds.

- [ ] **Step 6: Commit**

```bash
git add manifest/oracle.tsv scripts/oracle docs/superpowers/specs/2026-12-06-oracle-vm-control-design.md docs/superpowers/plans/2026-12-06-oracle-vm-control.md
git commit -m "feat(oracle): add target manifest and read-only status/logs CLI"
```

---

### Task 2: `open`, `close`, `restart`

**Files:**
- Modify: `scripts/oracle`

**Interfaces:**
- Consumes: `target_resources`, `ssh_run`, `load_config`, `resolve_host`, `M_*` arrays from Task 1.
- Produces: `do_open TARGET`, `do_close TARGET`, `do_restart TARGET`, `confirm PROMPT` (returns 0 when `ASSUME_YES=1` or the user answers `y`), `ensure_tailnet_rule PORT`. `main` gains the `open|close|restart` branch.

- [ ] **Step 1: Implement `confirm`, `ensure_tailnet_rule`, and the three actions**

- `confirm PROMPT` — `ASSUME_YES=1` → return 0; not a TTY → return 0; else `printf '%s [y/N] '` and read; `case` on `y|Y|yes`.
- `ensure_tailnet_rule PORT` — `ssh_run "sudo -n ufw status | grep -q '^$PORT/tcp.*tailscale0'"`; when absent, `ssh_run "sudo -n ufw allow in on tailscale0 to any port $PORT proto tcp"`. Called for 6080 when the `desktop` group runs and 8000 for `ledger`. Adding an existing rule is a no-op, so no `grep` gate is required for correctness, only for quieter output.
- `do_open TARGET` — `mapfile` the resources in manifest order. For `unit`: `ssh_run "sudo -n systemctl enable --now $u"`. For `session`: `ssh_run "tmux new-session -d -s $s 2>/dev/null || true; tmux has-session -t $s"`. Then `ensure_tailnet_rule 6080` if the target resolves to include `mt5-novnc`, `ensure_tailnet_rule 8000` if it includes `market-ledger`.
- `do_close TARGET` — same list reversed (`for ((i=n-1;i>=0;i--))`). `unit`: `ssh_run "sudo -n systemctl disable --now $u"`. `session`: `ssh_run "tmux kill-session -t $s 2>/dev/null || true"`.
- `do_restart TARGET` — for each resource read `is-active` and `is-enabled`; restart when `active`, start when `enabled` and not active, skip otherwise with `log_info "$u: disabled and inactive, skipped"`. Session: kill then recreate.
- Collect failures in `FAILED=()`; after the loop, `log_warn` each and `return 1` when non-empty. One unit failing never stops the group.
- Every remote call goes through a wrapper that prints `+ ssh <host> <cmd>` when `DRY_RUN=1` and returns 0 without executing. Detect a `sudo -n` failure by matching the stderr text `a password is required` and `die "sudo requires a password on the VM"`.
- `main` — for `open|close|restart`: `load_config`, `load_manifest`, resolve resources, print `Target: <t> (<n> resources)`, `confirm`, `resolve_host`, dispatch, print a one-line result.

- [ ] **Step 2: Verify the dry run changes nothing**

```bash
DRY_RUN=1 ./scripts/oracle close all      # prints every ssh+systemctl line, exit 0
DRY_RUN=1 ./scripts/oracle restart desktop
./scripts/oracle close all --yes --dry-run
```

Expected: the `systemctl disable --now` lines appear in reverse manifest order for `desktop`; no SSH connection is made (compare `date` before/after — under 1 second).

- [ ] **Step 3: Live round trip**

```bash
./scripts/oracle status                 # record active/enabled per unit
./scripts/oracle close desktop --yes
./scripts/oracle status desktop         # all inactive, all disabled
./scripts/oracle open desktop --yes
./scripts/oracle status desktop         # all active, all enabled, in manifest order
```

Confirm the second `status` shows every desktop unit `inactive disabled` and the third shows `active enabled`. Confirm `sudo -n ufw status | grep 6080` still has the tailnet rule.

- [ ] **Step 4: Verify partial-failure reporting**

Run `./scripts/oracle restart ledger --yes` twice in a row (the unit is idempotent), then simulate a failure with `./scripts/oracle restart desktop --yes` while `mt5-terminal` is known to exit non-zero on start — if it does not fail, temporarily rename one unit with `sudo -n systemctl stop` semantics is not possible; instead verify by pointing `ORACLE_HOST` at a host where `sudo -n` fails and confirming the message is `sudo requires a password on the VM` with exit 1.

- [ ] **Step 5: Verify the terminal session lifecycle**

```bash
./scripts/oracle open terminal --yes     # tmux session "oracle" created
./scripts/oracle status terminal         # running
./scripts/oracle close terminal --yes    # killed
./scripts/oracle status terminal         # stopped
./scripts/oracle restart terminal --yes  # recreated
```

- [ ] **Step 6: Commit**

```bash
git add scripts/oracle
git commit -m "feat(oracle): add open, close and restart for targets"
```

---

### Task 3: Link the command and add the bootstrap step

**Files:**
- Modify: `manifest/links.tsv`
- Modify: `bootstrap.sh`

**Interfaces:**
- Consumes: `scripts/oracle` from Tasks 1–2; `link_apply` from `lib/link.sh`; `run` from `lib/log.sh`.
- Produces: `~/.local/bin/oracle`; `step_oracle` in `bootstrap.sh`; `RUN_ORACLE` flag.

- [ ] **Step 1: Add the link row**

Append to `manifest/links.tsv`, outside the generated provider block:

```
scripts/oracle	~/.local/bin/oracle
```

- [ ] **Step 2: Add `--oracle` to `bootstrap.sh`**

- Defaults block: `RUN_ORACLE=0`.
- Usage: `--oracle         Write the Oracle VM config and check reachability`.
- Parser: `--oracle)   RUN_ORACLE=1; RUN_ALL=0 ;;`
- `step_oracle()`:
  - `local conf="$HOME/.config/hdf/oracle.conf"`
  - When the file is missing: `run mkdir -p "$(dirname "$conf")"` then write the five keys with the values from the spec's example, using `run` for the `mkdir` and a heredoc written only when `DRY_RUN=0`. When present, `log_info "$conf exists, leaving it unchanged"`.
  - Then, when `DRY_RUN=0`: `timeout 25 ssh -i "$HOME/Desktop/private-key.key" -o BatchMode=yes -o ConnectTimeout=10 hassan-cloud-system true` and `log_ok`/`log_warn` on the result. **Never `return 1`** — an unreachable VM must not fail a bootstrap on a fresh laptop.
- Main: after the `--services` block, `if [ "$RUN_ALL" = 1 ] || [ "$RUN_ORACLE" = 1 ]; then step_oracle || failed=1; fi`.

- [ ] **Step 3: Verify**

```bash
bash -n bootstrap.sh
bash bootstrap.sh --oracle --dry-run --no-update    # prints the mkdir/write lines, exit 0
bash bootstrap.sh --oracle --yes                    # conf already exists → "leaving it unchanged"
bash bootstrap.sh --links --dry-run | grep oracle   # the link row appears
bash bootstrap.sh --dry-run --no-update; echo "exit=$?"   # still 0
```

Then `bash bootstrap.sh --links` and confirm `readlink -f ~/.local/bin/oracle` resolves into the repo and `oracle status` runs from any directory.

- [ ] **Step 4: Commit**

```bash
git add manifest/links.tsv bootstrap.sh
git commit -m "feat(oracle): link the command and add a bootstrap step"
```

---

### Task 4: `hdf` menu entry and README

**Files:**
- Modify: `bin/hdf`
- Modify: `README.md`

**Interfaces:**
- Consumes: `oracle` on `PATH` (Task 3); `show_output` in `bin/hdf`.
- Produces: nothing consumed later.

- [ ] **Step 1: Add the menu entry**

In the main `whiptail --menu`, add `oracle 'Control the Oracle VM'` before `quit`. Raise the menu height by one. New `case` arm:

```bash
oracle)
  target="$(whiptail --title 'Oracle VM' --menu 'Target' 16 60 5 \
    desktop 'GUI desktop + MT5' terminal 'tmux workspace' ledger 'Market Ledger' \
    all 'Everything' status 'Show status (read-only)' 3>&1 1>&2 2>&3)" || continue
  if [ "$target" = status ]; then show_output "$ROOT/scripts/oracle" status; continue; fi
  action="$(whiptail --title "Oracle: $target" --menu 'Action' 14 60 4 \
    open 'Start and enable' close 'Stop and disable' restart 'Restart' \
    logs 'Show recent logs' 3>&1 1>&2 2>&3)" || continue
  if [ "$action" = logs ]; then show_output "$ROOT/scripts/oracle" logs "$target"; continue; fi
  if whiptail --yesno "oracle $action $target?" 8 60; then
    show_output "$ROOT/scripts/oracle" "$action" "$target" --yes
  fi ;;
```

Call `"$ROOT/scripts/oracle"`, not bare `oracle`, so the menu works before links are applied.

- [ ] **Step 2: Add the README section**

After "Return to official login", before "Claude Desktop proxy": an "Oracle VM" section listing the command table from the spec, the `bootstrap.sh --oracle` setup step, the config file path and its five keys, and one paragraph stating that `close` disables units, that SSH/Tailscale are never touched, and that `close terminal` kills the tmux workspace rather than blocking SSH.

- [ ] **Step 3: Verify**

```bash
bash -n bin/hdf
# menu smoke test: run hdf, choose oracle → status, confirm the table renders
```

- [ ] **Step 4: Commit**

```bash
git add bin/hdf README.md
git commit -m "docs(oracle): document the command and add an hdf menu entry"
```

---

### Task 5: Add the 100MilionSeek provider to the catalog

The provider is already live in `~/.config/opencode/opencode.json` but absent from `providers/catalog.toml`, so no `milionseek-<agent>` command exists and `providers map` does not export its key.

**Files:**
- Modify: `providers/catalog.toml`
- Modify: `manifest/secrets.tsv` (written by the wizard)
- Modify: `manifest/links.tsv` (generated block, written by `sync`)

**Interfaces:**
- Consumes: `scripts/providers add` from the existing lifecycle work; `~/.config/secrets/milionseek.key` already exists.
- Produces: `[providers.milionseek]` in the catalog; `milionseek-<agent>` links for `claude, codex, opencode, qwen, commandcode, mimo`; `MILIONSEEK_API_KEY` in `~/.config/hdf/providers.map`.

- [ ] **Step 1: Confirm the live values match what will be recorded**

```bash
python3 -c "
import json,pathlib
p=json.loads((pathlib.Path.home()/'.config/opencode/opencode.json').read_text())
print(json.dumps(p['providers']['milionseek'], indent=2))"
```

Expected: `baseURL` `https://100milionseek.top/v1`, model `deepseek-v4.1-flash-free`, context `198000`, key file `milionseek.key`. If any value differs, use the live value and say so in the commit message.

- [ ] **Step 2: Run the wizard in dry-run, then for real**

```bash
python3 scripts/providers add --dry-run \
  --id milionseek --name '100MilionSeek' \
  --openai-base-url https://100milionseek.top/v1 \
  --key-file milionseek.key --env-key MILIONSEEK_API_KEY \
  --model deepseek-v4.1-flash-free --context 198000 --yes

python3 scripts/providers add \
  --id milionseek --name '100MilionSeek' \
  --openai-base-url https://100milionseek.top/v1 \
  --key-file milionseek.key --env-key MILIONSEEK_API_KEY \
  --model deepseek-v4.1-flash-free --context 198000 --yes
```

Expected: a diff for `catalog.toml` and `secrets.tsv` in the dry run; the real run prints `Added milionseek`, the key path, and exits 0 because `milionseek.key` exists and is non-empty.

- [ ] **Step 3: Verify the catalog, links and env map**

```bash
python3 scripts/providers list --tsv | grep milionseek
ls -l ~/.local/bin/milionseek-opencode ~/.local/bin/milionseek-codex
grep -c MILIONSEEK_API_KEY ~/.config/hdf/providers.map      # expect 1
stat -c %a ~/.config/hdf/providers.map                      # expect 600
python3 scripts/providers test milionseek                    # expect an HTTP status, never a key
```

- [ ] **Step 4: Confirm OpenCode is untouched**

```bash
diff <(git -C . show HEAD:configs/agents/opencode/opencode.json 2>/dev/null) /dev/null >/dev/null 2>&1
python3 -c "
import json,pathlib
p=pathlib.Path.home()/'.config/opencode/opencode.json'
d=json.loads(p.read_text())
print(sorted(d['providers']))"
```

Expected: `milionseek` still present with the same `baseURL` and model list as Step 1. `providers add` calls `sync` and `attach`, and `attach` defaults exclude OpenCode, so the file must be byte-identical to its pre-task state — confirm with `md5sum` captured before Step 2.

- [ ] **Step 5: Commit**

```bash
git add providers/catalog.toml manifest/secrets.tsv manifest/links.tsv
git commit -m "feat(providers): add 100MilionSeek to the catalog"
```

---

### Task 6: Whole-branch verification and PR

**Files:** none modified.

- [ ] **Step 1: Full dry-run bootstrap**

```bash
bash bootstrap.sh --dry-run --no-update; echo "exit=$?"
```

Expected `exit=0` and no changes.

- [ ] **Step 2: End-to-end command check**

```bash
oracle status
oracle status all
oracle logs desktop -n 3
DRY_RUN=1 oracle close all
oracle close all --yes && oracle status all
oracle open all --yes && oracle status all
```

Expected: the final `status` shows desktop and ledger `active enabled`, terminal session `running`.

- [ ] **Step 3: Push and open the PR**

```bash
git push -u origin feat/oracle-vm-control
gh pr create --title "feat: Oracle VM control and 100MilionSeek provider" \
  --body "Adds \`oracle open|close|restart|status|logs\` for the Oracle VM, backed by \`manifest/oracle.tsv\` and \`bootstrap.sh --oracle\`. Adds the 100MilionSeek provider to the catalog. Spec: docs/superpowers/specs/2026-12-06-oracle-vm-control-design.md"
```

Report the PR link. Merge only after CI is green.

---

## Self-Review

**Spec coverage:** naming decision → Task 1 Step 2 + Task 3 Step 1; target table → Task 1 Step 1; semantics table → Task 2 Step 1; never-touched list → Task 1 Step 2 (`PROTECTED`) + Task 2 Step 1 (no UFW deletion); `close terminal` note → Task 2 Step 5; config file → Task 1 Step 5 + Task 3 Step 2; files table → Tasks 1–5; manifest format → Task 1 Step 1; safety → Tasks 1 Step 4, 2 Steps 2 and 4; provider catalog update → Task 5. Nothing uncovered.

**Step scan:** each step names one command or one function set. No "handle edge cases" or TBD.

**Type consistency:** `ssh_run`, `resolve_host`, `load_manifest`, `target_resources`, `confirm`, `ensure_tailnet_rule`, `do_open`, `do_close`, `do_restart`, `M_TARGET/M_KIND/M_NAME`, `SSH_HOST`, `ORACLE_TMUX_SESSION`, `RUN_ORACLE` are used with one spelling throughout.

**Review Focus coverage:** (1) unreachable VM → Task 1 Step 5 (`ORACLE_HOST=10.255.255.1`) and Task 3 Step 2 (bootstrap must not fail); (2) partial failure → Task 2 Step 4; (3) close/open round trip → Task 2 Step 3 and Task 6 Step 2; (4) protected unit → Task 1 Step 4; (5) missing config → Task 1 Step 2 `die` and Task 6 Step 2 on a fresh `HOME` where practical.
