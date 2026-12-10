# VM config tracking Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Put the Oracle VM's systemd units and helper scripts under version control and add `oracle provision` to push them, with drift reporting and no silent overwrites.

**Architecture:** A new `manifest/vm.tsv` lists repo source → absolute VM path → mode → owner → description. `scripts/oracle` gains a `provision` verb that reuses its existing `resolve_host`/`ssh_run`/`confirm` plumbing, diffs each file over one multiplexed SSH connection, and writes only what `--yes` approves. `bootstrap.sh --oracle` calls it after a successful reachability probe and treats failure as a warning.

**Tech Stack:** Bash (existing `lib/log.sh` helpers), POSIX-ish coreutils over SSH, `diff -u`, `mktemp` + `install` for atomic placement.

**Spec:** `docs/superpowers/specs/2026-12-10-vm-config-tracking-design.md`

## Global Constraints

- A manifest source must be a regular file under `configs/vm/`. A manifest row whose remote path is not under `/etc/systemd/system/` or `/home/ubuntu/` is a hard error.
- `provision` never deletes a remote file. Orphans are reported only.
- `provision` never restarts or enables a unit. Writing files and activating them are separate decisions; `oracle restart` already exists.
- No remote write happens without `--yes`. `--dry-run` prints the plan and touches nothing on the VM.
- Remote writes are atomic: `cat > tmp`, `chmod`/`chown`, then `mv` into place.
- `systemctl daemon-reload` runs at most once per run, and only if a file under `/etc/systemd/system/` was written.
- `bootstrap.sh --oracle` must exit 0 when the VM is unreachable (existing contract: the VM is optional).
- Repo has no test suite and AGENTS.md makes testing opt-in; each task's gate is its stated verification commands, run and read.
- All new shell must pass `bash -n` and `shellcheck` if available.

## Review Focus

- **A manifest row pointing outside the allowed roots** — a "write anywhere as root" hole; the loader must reject it, not trust the data.
- **A tab or missing field in `vm.tsv`** — silently skipping a row means a unit is never provisioned and nobody notices; it must be a hard error naming the line.
- **`--dry-run` over a host that cannot be reached** — must still print what it would do, because the machine is the thing being set up; must not `die` on the key check (the existing `resolve_host` already handles this and must be preserved).
- **`mv` across filesystems or an interrupted `cat`** — a half-written unit could leave a service unbootable; `mktemp` must be created in the destination directory so `mv` is a rename.
- **A file that differs but the user answers "no"** — the run must report it as skipped and exit non-zero, not as if it were written.

---

### Task 1: Manifest and its loader

**Files:**
- Create: `manifest/vm.tsv`
- Modify: `scripts/oracle` (add `VM_MANIFEST` constant, array declarations, `load_vm_manifest()`)

**Interfaces:**
- Consumes: nothing new; uses `die` and `log_err` from `lib/log.sh`, `$ROOT` already defined at the top of `scripts/oracle`.
- Produces: `load_vm_manifest()` fills parallel arrays `VM_SRC`, `VM_DST`, `VM_MODE`, `VM_OWNER`, `VM_DESC` (all `declare -a`), in manifest order. Dies on any malformed row, duplicate destination, non-regular source, or destination outside the two allowed roots.

- [ ] **Step 1: Create the manifest with one real row**

```
# vm: source<TAB>remote-path<TAB>mode<TAB>owner<TAB>description
# Only paths under /etc/systemd/system/ and /home/ubuntu/ are allowed.
configs/vm/systemd/mt5-xvfb.service	/etc/systemd/system/mt5-xvfb.service	644	root:root	Virtual display :99
```

- [ ] **Step 2: Add the constant and arrays next to the existing manifest block**

In `scripts/oracle`, beside `MANIFEST="$ROOT/manifest/oracle.tsv"`:

```bash
VM_MANIFEST="$ROOT/manifest/vm.tsv"
```

- [ ] **Step 3: Write `load_vm_manifest()`**

Signature: `load_vm_manifest()` — no arguments, returns 0, dies on error. Approach: `while IFS=$'\t' read -r src dst mode owner desc`, strip `\r`, skip `''` and `#*` rows, then validate in this order and `die "$VM_MANIFEST:$LINENO_LIKE: ..."`-style messages naming the offending row:

1. all five fields non-empty (`#` in `desc` allowed)
2. `$src` starts with `configs/vm/` and is a regular file (`[ -f "$ROOT/$src" ]`)
3. `$dst` matches `/etc/systemd/system/*` or `/home/ubuntu/*` and contains no `..`
4. `$mode` is three octal digits
5. `$owner` matches `^[a-z_][a-z0-9_-]*:[a-z_][a-z0-9_-]*$`
6. `$dst` not already seen

- [ ] **Step 4: Verify the loader accepts and rejects**

```bash
cd ~/Desktop/coding/hassan-dot-files
bash -n scripts/oracle                                   # expect: no output
# accept
mkdir -p configs/vm/systemd && cp /tmp/x.service configs/vm/systemd/mt5-xvfb.service 2>/dev/null || true
# reject: temporary bad row
printf 'configs/vm/systemd/mt5-xvfb.service\t/tmp/evil\t644\troot:root\tbad\n' >> manifest/vm.tsv
bash -c 'source scripts/oracle' 2>&1 | head -3         # or run any subcommand that loads it
git checkout manifest/vm.tsv 2>/dev/null || sed -i '$d' manifest/vm.tsv
```

Expected: the bad row produces a non-zero exit naming `/tmp/evil`; removing it restores 0.

- [ ] **Step 5: Commit**

```bash
git add manifest/vm.tsv scripts/oracle
git commit -m "feat(oracle): load vm manifest for config provisioning"
```

---

### Task 2: The tracked files themselves

**Files:**
- Create: `configs/vm/systemd/{mt5-xvfb,mt5-vnc,mt5-novnc,mt5-terminal,desktop-session,market-ledger}.service`
- Create: `configs/vm/systemd/desktop-session.service.d/timeout.conf`
- Create: `configs/vm/home/{desktop-session,novnc}.sh`
- Modify: `manifest/vm.tsv` (complete the list)

**Interfaces:**
- Consumes: `load_vm_manifest()` from Task 1; sources must be regular files under `configs/vm/`.
- Produces: nine tracked files whose remote paths are the same nine the VM runs today.

- [ ] **Step 1: Pull the current bytes from the VM verbatim**

```bash
for u in mt5-xvfb mt5-vnc mt5-novnc mt5-terminal desktop-session market-ledger; do
  ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system "cat /etc/systemd/system/$u.service" \
    > "configs/vm/systemd/$u.service"
done
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system \
  "cat /etc/systemd/system/desktop-session.service.d/timeout.conf" \
  > configs/vm/systemd/desktop-session.service.d/timeout.conf
for s in desktop-session novnc; do
  ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system "cat /home/ubuntu/$s.sh" \
    > "configs/vm/home/$s.sh"
done
```

- [ ] **Step 2: Verify the pulled bytes match the VM exactly**

```bash
for u in mt5-xvfb mt5-vnc mt5-novnc mt5-terminal desktop-session market-ledger; do
  ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system "cat /etc/systemd/system/$u.service" \
    | diff -q - "configs/vm/systemd/$u.service" && echo "same: $u"
done
```

Expected: `same:` for all six, plus the drop-in and both scripts.

- [ ] **Step 3: Complete `manifest/vm.tsv`**

Nine rows, sources as above, destinations as the VM paths, modes `644` for units and the drop-in, `755` for the two scripts, owners `root:root` for everything under `/etc/systemd/system/` and `ubuntu:ubuntu` for the two under `/home/ubuntu/`.

- [ ] **Step 4: Verify every manifest row resolves**

```bash
awk -F'\t' '!/^#/ && NF {print $1}' manifest/vm.tsv | while read -r s; do
  [ -f "$s" ] && echo "ok: $s" || echo "MISSING: $s"
done
```

Expected: nine `ok:` lines, no `MISSING:`.

- [ ] **Step 5: Commit**

```bash
git add configs/vm manifest/vm.tsv
git commit -m "feat(vm): track the oracle vm units and helper scripts"
```

---

### Task 3: `oracle provision` — report only

**Files:**
- Modify: `scripts/oracle` (add `do_provision_report()`, wire `provision` into `usage` and the `main` case)

**Interfaces:**
- Consumes: `load_vm_manifest()` (Task 1), `resolve_host()`, `ssh_run()`, `log_*` — all existing.
- Produces: `do_provision()` that, when `ASSUME_YES=0`, prints a `STATE<TAB>path<TAB>description` table and returns 1 if anything is not `same`. `STATE` is one of `same`, `differs`, `absent`, `orphan`.

- [ ] **Step 1: Write the remote comparison script**

Approach: one `ssh_run` call that emits, per manifest row, `path|sha256-or-MISSING`. Build it in a loop like `do_status` does, so it stays one round trip:

```bash
remote="true"
for i in "${!VM_DST[@]}"; do
  remote="$remote; printf '%s|%s\\n' '${VM_DST[$i]}' \"\$(sha256sum '${VM_DST[$i]}' 2>/dev/null | cut -d' ' -f1 || echo MISSING)\""
done
```

Compare locally against `sha256sum "$ROOT/${VM_SRC[$i]}"`.

- [ ] **Step 2: Implement `do_provision_report()`**

Signature: `do_provision_report()` — no args, returns 0 when every row is `same`, 1 otherwise. Prints one line per row: `printf '%-8s %s  (%s)\n' "$state" "$dst" "$desc"`. For `differs`, also fetch the remote copy and print `diff -u` of the first 40 lines.

Orphan detection: a second remote call, `find /etc/systemd/system -maxdepth 1 -name '*.service' -newer /etc/hostname` is wrong (mtime is not provenance). Instead list the directory and subtract the manifest, restricted to a fixed prefix so the result is reviewable:

```bash
ping=$(ssh_run "ls -1 /etc/systemd/system/*.service 2>/dev/null; ls -1 /home/ubuntu/*.sh 2>/dev/null")
```

Any path in `$ping` not in `VM_DST` is printed as `orphan`. This is advisory: it is not part of the exit status, because a VM legitimately runs units the repo does not own. Never act on it.

- [ ] **Step 3: Wire it into `usage` and `main`**

Add to the usage body:

```
  provision    Push tracked VM config; reports drift, writes only with --yes
```

Add `provision` to the allowed-actions `case` and a `provision) do_provision ;;` branch. `provision` takes no target, so a supplied target is an error: `log_err "provision takes no target"; exit 2`.

- [ ] **Step 4: Verify against the live VM**

```bash
cd ~/Desktop/coding/hassan-dot-files
bash -n scripts/oracle
oracle provision --dry-run          # expect: 9 rows, all `same` (files just pulled), exit 0
# introduce drift on purpose
printf '\n# drift\n' >> configs/vm/systemd/mt5-xvfb.service
oracle provision --dry-run          # expect: mt5-xvfb `differs` + a diff, exit 1
git checkout configs/vm/systemd/mt5-xvfb.service
```

- [ ] **Step 5: Commit**

```bash
git add scripts/oracle
git commit -m "feat(oracle): report vm config drift without writing"
```

---

### Task 4: `oracle provision` — apply

**Files:**
- Modify: `scripts/oracle` (add `do_provision()` write path)

**Interfaces:**
- Consumes: `do_provision_report()`'s state computation (factor it so both verbs share one comparison, e.g. `provision_states()` filling `PS_STATE[]`), `confirm()`.
- Produces: `do_provision()` that writes only rows whose state is `differs` or `absent`, and only when `ASSUME_YES=1` or `confirm` returns 0.

- [ ] **Step 1: Add the atomic write helper**

Signature: `provision_write() { local src="$1" dst="$2" mode="$3" owner="$4"; }` — returns non-zero on any failure. Approach: one `ssh_run` per file that runs

```sh
d=$(dirname 'DST'); t=$(mktemp "$d/.provision.XXXXXX") || exit 1
cat > "$t" && chmod MODE "$t" && chown OWNER "$t" && mv -f "$t" 'DST'
```

with the file's bytes supplied on stdin. `ssh_run` currently passes `-n`, which closes stdin; add an optional stdin-carrying variant rather than changing `ssh_run`'s contract for every existing caller.

- [ ] **Step 2: Implement the apply path**

After the report, if `ASSUME_YES=0`, call `confirm "write N file(s) to the VM?"`; on refusal print `log_warn "skipped: ..."` per changed file and return 1. Otherwise loop the changed rows through `provision_write`, tracking failures.

- [ ] **Step 3: `daemon-reload` once**

After the loop, if any written destination started with `/etc/systemd/system/`, run `ssh_run 'sudo -n systemctl daemon-reload'` exactly once. Never run it in `--dry-run`.

- [ ] **Step 4: Verify a real write and a real refusal**

```bash
# refusal path
printf '\n# drift\n' >> configs/vm/systemd/mt5-xvfb.service
oracle provision </dev/null; echo "exit=$?"        # expect: exit 1, VM unchanged
ssh ... 'grep -c drift /etc/systemd/system/mt5-xvfb.service'   # expect: 0
# apply path
oracle provision --yes; echo "exit=$?"              # expect: exit 0
ssh ... 'grep -c drift /etc/systemd/system/mt5-xvfb.service'   # expect: 1
# restore
git checkout configs/vm/systemd/mt5-xvfb.service && oracle provision --yes
```

- [ ] **Step 5: Commit**

```bash
git add scripts/oracle
git commit -m "feat(oracle): apply vm config with explicit confirmation"
```

---

### Task 5: Bootstrap integration and docs

**Files:**
- Modify: `bootstrap.sh` (`step_oracle`, after the reachability probe)
- Modify: `README.md` ("Oracle VM" section)

**Interfaces:**
- Consumes: `oracle provision --yes` / `--dry-run` (Tasks 3–4), the existing `log_*`/`run` helpers, `DRY_RUN`.
- Produces: no new shell interface; `step_oracle` keeps its current exit contract (unreachable VM ⇒ 0).

- [ ] **Step 1: Call provision after a successful probe**

Where `step_oracle` currently logs the reachable candidate, add: if reachable, run `"$ROOT/scripts/oracle" provision --yes` (or `--dry-run` when `DRY_RUN=1`); on non-zero, `log_warn "vm config not fully applied"` and **do not** set `failed`. If unreachable, `log_warn` and return 0 exactly as today.

- [ ] **Step 2: Verify the four paths**

```bash
bash bootstrap.sh --oracle --dry-run --no-update          # expect: exit 0, prints the provision dry-run table
bash bootstrap.sh --oracle --no-update                    # expect: exit 0, "all files same"
ORACLE_HOST=192.0.2.1 ORACLE_FALLBACK_IP= bash bootstrap.sh --oracle --no-update \
  ; echo "exit=$?"                                        # expect: exit 0 with a warn
```

- [ ] **Step 3: Document it**

In `README.md`'s "Oracle VM" section add a short subsection: what `provision` does, the four drift states, that it never deletes and never restarts, and that `~/.vnc/passwd` and `/opt/market-ledger` are deliberately untracked.

- [ ] **Step 4: Commit**

```bash
git add bootstrap.sh README.md
git commit -m "feat(bootstrap): provision vm config during --oracle"
```

---

### Task 6: End-to-end proof on a clean checkout

**Files:** none (verification only)

- [ ] **Step 1: Prove a fresh clone can rebuild the config**

```bash
cd "$(mktemp -d)" && git clone ~/Desktop/coding/hassan-dot-files repo && cd repo
bash bootstrap.sh --oracle --dry-run --no-update | grep -c provision
```

Expected: the provision step appears in the dry-run plan.

- [ ] **Step 2: Prove idempotence**

```bash
oracle provision --dry-run; echo "exit=$?"     # expect: 9 `same`, exit 0
oracle provision --yes; echo "exit=$?"         # expect: exit 0, nothing written
```

- [ ] **Step 3: Prove the services still run**

```bash
oracle status; echo "exit=$?"                  # expect: all active/enabled, exit 0
curl -s -o /dev/null -w '%{http_code}\n' http://100.64.159.79:6080/vnc.html   # expect: 200
```

- [ ] **Step 4: Record the result in the ledger**

Append a `Task 6: complete (...)` line to `.superpowers/sdd/2026-12-10-vm-config-tracking/progress.md` with the four verification outputs.
