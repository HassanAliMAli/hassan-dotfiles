# VM config tracking — Design

Date: 2026-12-10
Status: Approved
Related: `2026-12-06-oracle-vm-control-design.md`

## Intent

The files that make the Oracle VM behave as it does today — six systemd units,
one drop-in, and two helper scripts — live on the VM and nowhere else. `oracle`
can start and stop them, but cannot recreate them. A VM rebuilt from scratch
would come up with a stock XFCE at 1080p, no x11vnc tuning, and a 90-second stop
timeout. This design puts those files in the repo and adds one command that
pushes them to the VM.

## Why

The previous design already recorded two out-of-repo fixes as accepted costs: the
`timeout.conf` drop-in ("a VM rebuilt from scratch loses this drop-in until it is
re-applied") and, added today, the 1600x900 geometry and the x11vnc tuning. A
cost paid twice becomes a defect. Tracking the files turns "remember to re-apply
these" into `oracle provision`.

## Non-goals

- Provisioning the VM from zero: installing XFCE, Wine, MetaTrader 5, noVNC,
  Tailscale, or the Tailscale auth key. Those are install-time concerns with
  fragile inputs (MT5 installer, Wine prefix) and belong to a separate effort.
- `/opt/market-ledger`'s code and `.env`. The unit is a three-line launcher for a
  separate project; its source stays with that project and its secrets with the
  VM.
- `~/.vnc/passwd`. A VNC password file is a DES one-way hash; it is generated on
  the VM by `x11vnc -storepasswd` and never round-trips through git.

## Approaches

### A. `oracle provision` — a subcommand reading a manifest (chosen)

`manifest/vm.tsv` maps repo-relative sources to absolute VM paths. `oracle
provision` reads it, diffs each file over the existing SSH connection, and
writes only what differs. The `oracle` CLI already owns the host resolution, the
config file, the SSH multiplexing and the confirmation prompt; a new verb reuses
all of it.

Trades off: `scripts/oracle` grows by roughly 120 lines.

### B. A separate `scripts/vm-provision`

Keeps `oracle` small, but duplicates `ssh_run`, `resolve_host`, the config
loading and the `--yes`/`--dry-run` handling. Two scripts that both SSH to the
same host with the same key and the same config is a defect waiting to happen;
the duplication would have to be factored into `lib/` first, which is more work
than A.

### C. Full provisioning (Ansible-shaped)

Predictable, idempotent, and far larger than today's need. The user is not
rebuilding the VM; they are preserving configuration that took an evening to
tune. C is the right shape only once install-time concerns are in scope.

## The manifest

Tab-separated, same shape as `manifest/oracle.tsv` and `manifest/links.tsv`:

```
# vm: source<TAB>remote-path<TAB>mode<TAB>owner<TAB>description
configs/vm/systemd/mt5-xvfb.service    /etc/systemd/system/mt5-xvfb.service    644  root:root   Virtual display :99
configs/vm/home/desktop-session.sh     /home/ubuntu/desktop-session.sh         755  ubuntu    XFCE session launcher
```

Every source must be a regular file. A path outside the two allowed roots
(`/etc/systemd/system/`, `/home/ubuntu/`) is a manifest error, not a "write
anywhere" feature: the manifest is data, and data must not be able to aim a
root-owned write at an arbitrary path.

## Drift

`provision` never overwrites silently. Per file it reports one of:

| State | Meaning | Action |
|-------|---------|--------|
| `same` | bytes match | nothing |
| `differs` | both exist, bytes differ | write only with `--yes` |
| `absent` | missing on the VM | write only with `--yes` |
| `orphan` | remote path exists but is not in the manifest | report only, never delete |

`--dry-run` prints the same table and writes nothing. Without `--yes`, a run
that has anything to change prints the table and exits non-zero, so a scripted
call cannot quietly rewrite the VM.

`differs` also prints a unified diff of the first 40 lines, so the drift can be
read before it is accepted.

Orphans are reported and left alone. Deleting a file the manifest does not
mention is exactly the case where a stale manifest removes something the user
needs.

## Applying

Writes go over the existing SSH connection, one `mktemp`-and-`install` per file:

1. `cat > <remote-tmp>` with the file's bytes
2. `chmod <mode> && chown <owner>` and `mv` into place — an atomic rename, so a
   dropped connection never leaves a half-written unit
3. after any `/etc/systemd/system/` write: `systemctl daemon-reload`, once, at
   the end of the run, not per file

Restarting units is **not** part of `provision`. Writing a unit and activating it
are separate decisions, and `oracle restart desktop` already exists.

## Bootstrap integration

`bootstrap.sh --oracle` currently writes `~/.config/hdf/oracle.conf` and probes
reachability. It gains one step after the probe:

- host reachable → run `oracle provision --yes`, log the result
- host unreachable → `log_warn` and continue, exit status unchanged

The VM is optional on a fresh laptop; the existing `step_oracle` already treats
unreachable as a warning, and `provision` inherits that. A first-run bootstrap on
a machine that has the repo but no VM must not fail.

`--dry-run` on bootstrap passes `--dry-run` to `provision`, so a dry bootstrap
still writes nothing anywhere.

## What stays out of the repo

- `~/.vnc/passwd` — one-way hash, generated on the VM
- `/opt/market-ledger/**` — separate project
- `/etc/systemd/system/*.bak` — the VM's own backups, not source
- `~/.mt5hang/**` — Wine prefix, install-time

## Files

New:
```
manifest/vm.tsv
configs/vm/systemd/{mt5-xvfb,mt5-vnc,mt5-novnc,mt5-terminal,desktop-session,market-ledger}.service
configs/vm/systemd/desktop-session.service.d/timeout.conf
configs/vm/home/{desktop-session,novnc}.sh
```

Changed:
```
scripts/oracle          provision verb + manifest loader
bootstrap.sh            provision step inside --oracle
manifest/links.tsv      no change: VM files are not symlinked into $HOME
README.md               "Oracle VM" section: what provision does, drift table
```
