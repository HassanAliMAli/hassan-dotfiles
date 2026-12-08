# Oracle VM control — Design

Date: 2026-12-06
Status: Approved
Related: `2026-12-05-provider-lifecycle-design.md`

## Intent

One command controls the Oracle Cloud VM from any machine that has this
dotfiles repo: `oracle open desktop`, `oracle close terminal`, `oracle restart all`.
No SSH aliases, no remembered unit names, no manual `systemctl` over SSH.

## Why

The VM runs six app units plus a tmux workspace, and today the only way to drive
them is `ssh ubuntu@...` followed by a `systemctl` incantation typed from memory.
The unit list, the dependency order, the UFW rules and the SSH identity all live
in one person's head. Putting them in a manifest makes them reviewable and
reproducible on a fresh machine.

## Naming decision

`oracle` is a single command with subcommands:

```bash
oracle open desktop
oracle close desktop
oracle restart desktop
oracle open terminal
oracle close terminal
oracle restart terminal
oracle open ledger
oracle open all
oracle close all
oracle status [target]
oracle logs <target> [-n N] [-f]
```

The literal form `open oracle desktop` is **not** used. `/usr/bin/open` is a
symlink to `xdg-open` and Nushell has a builtin `open`; shadowing either breaks
`open file.pdf`. A single `oracle` command keeps the global namespace clean and
gives room for `status` and `logs`.

## Targets

A target is a named group of resources. `manifest/oracle.tsv` defines them.

| Target | Resources | Order |
| --- | --- | --- |
| `desktop` | `mt5-xvfb`, `desktop-session`, `mt5-vnc`, `mt5-novnc`, `mt5-terminal` | as listed |
| `terminal` | tmux session `oracle` | — |
| `ledger` | `market-ledger` | — |
| `all` | `desktop` + `terminal` + `ledger` | desktop, terminal, ledger |

Start order is manifest order (`mt5-xvfb` first, `mt5-terminal` last). Stop
order is the reverse, so `mt5-terminal` and the X clients go before `mt5-xvfb`.

`all` is computed, not listed, so a new target is picked up automatically.

## Semantics

| Command | Behaviour |
| --- | --- |
| `open <target>` | `systemctl enable --now` every unit in the group, in order; create the tmux session for `terminal`; ensure the tailnet UFW rules |
| `close <target>` | `systemctl disable --now` every unit in the group, in reverse order; kill the tmux session for `terminal` |
| `restart <target>` | Restart units that are `active`; start units that are `enabled` but inactive; skip units that are both disabled and inactive. For `terminal`, recreate the tmux session if it existed. |
| `status [target]` | Table of `unit`, `active`, `enabled` (and the tmux session for `terminal`). Read-only. |
| `logs <target>` | `journalctl -u <unit> -n 50 --no-pager` per unit, prefixed with the unit name. |

`close` uses `disable --now`, not `stop`. The point of `close all` is that the
machine stays closed after a reboot. `open` re-enables, so the round trip is
lossless.

### What is never touched

`tailscaled`, `fail2ban`, `ssh`/`sshd`, and UFW's `22/tcp` rule. Blocking SSH or
Tailscale removes the only way back into the machine — including the way to run
`oracle open` again. The script refuses any manifest row naming a protected unit
and fails before doing anything else.

`close` does **not** remove the tailnet UFW rules for 6080/8000. A stopped
process cannot listen, so the port is closed regardless; keeping the rule makes
`close` idempotent and non-destructive, and `open` re-adds the rules anyway.

### `close terminal` is not a network switch

`terminal` means the persistent tmux workspace, not SSH access. See above: SSH
is the control channel. `close terminal` kills the tmux session; the machine
stays reachable.

## Connectivity

`~/.config/hdf/oracle.conf`, written by `bootstrap.sh --oracle`:

```sh
ORACLE_HOST=hassan-cloud-system          # tailnet MagicDNS name
ORACLE_USER=ubuntu
ORACLE_IDENTITY=$HOME/Desktop/private-key.key
ORACLE_FALLBACK_IP=140.245.37.253        # public IP, used when DNS fails
ORACLE_TIMEOUT=15
ORACLE_SETTLE=25
```

Resolution order: `ORACLE_HOST` first, then `ORACLE_FALLBACK_IP`. The first
candidate whose `ssh -o BatchMode=yes -o ConnectTimeout=$ORACLE_TIMEOUT` probe
succeeds is used for the whole invocation. No key is read, printed or copied —
`ssh` reads it from disk.

Every remote command runs under `sudo -n`. The VM has passwordless sudo
configured for `ubuntu`; if that ever changes the script reports
`sudo requires a password on the VM` and exits without a partial change.

## Files

| Path | Change |
| --- | --- |
| `manifest/oracle.tsv` | New. `target<TAB>kind<TAB>name`, e.g. `desktop<TAB>unit<TAB>mt5-xvfb`. |
| `scripts/oracle` | New. Bash CLI, sources `lib/log.sh`, honours `DRY_RUN`. |
| `manifest/links.tsv` | New row: `scripts/oracle` → `~/.local/bin/oracle`. |
| `manifest/secrets.tsv` | No change. |
| `bootstrap.sh` | New `--oracle` step: write `~/.config/hdf/oracle.conf` if missing, then probe reachability and report. Never fails the bootstrap when the VM is unreachable. |
| `bin/hdf` | New `oracle` menu entry: pick target, pick action, show output. |
| `README.md` | New "Oracle VM" section. |

`scripts/oracle` is linked, not copied, so `git pull` updates the live command.

## Manifest format

```
# oracle: target<TAB>kind<TAB>name
# kind is `unit` (systemd) or `session` (tmux).
desktop	unit	mt5-xvfb
desktop	unit	desktop-session
desktop	unit	mt5-vnc
desktop	unit	mt5-novnc
desktop	unit	mt5-terminal
terminal	session	oracle
ledger	unit	market-ledger
```

Rows keep file order. A row may appear for a group only once per name; duplicates
are rejected. `all` must not appear as a target in the file — it is reserved and
computed.

## Safety

- `close` and `restart` print the resolved target and unit list, then ask for
  confirmation. `--yes` skips it; `DRY_RUN=1` prints the `ssh`/`systemctl`
  commands and changes nothing.
- A failed `systemctl` on one unit does not abort the group; the script collects
  failures, continues, and exits non-zero with a summary.
- `open` verifies the tailnet rule for 6080 with `ufw status` and adds it with
  `ufw allow in on tailscale0 to any port 6080 proto tcp` when missing. Adding an
  existing rule is a no-op in UFW, so this is idempotent.
- Unknown target, unknown action, empty manifest → usage error, exit 2, nothing
  executed.

## Out of scope

- Provisioning the VM itself (units, Wine, MT5, noVNC). This controls what is
  already installed.
- VNC password rotation.
- Multi-host support: one VM per config file.

## Provider catalog update (same branch)

While adding this, the catalog gains the provider that is already live in
OpenCode: **100MilionSeek** (`milionseek`), base `https://100milionseek.top/v1`,
key `milionseek.key`, model `deepseek-v4.1-flash-free`, context `198000`.

Additions:

- `providers/catalog.toml`: `[providers.milionseek]`
- `manifest/secrets.tsv`: `~/.config/secrets/milionseek.key`
- `python3 scripts/providers sync --apply` generates `milionseek-<agent>` links
  and adds the env-map row.

`scripts/providers add --id milionseek ...` does all three in one validated step,
so the catalog and the secrets manifest cannot drift.

Known gap, not fixed here: the catalog stores one `model` per provider, while
`~/.config/opencode/opencode.json` lists two for Token Harbor
(`deepseek-v4.1-flash:free`, `mimo-v2.6-flash:free`). `provider-switch` merges
with `setdefault` and preserves extra models, so the second entry survives a
switch. Supporting multiple models per provider is a separate change.
