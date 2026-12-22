# Oracle VM control

> Moved from the README. The short version is in the
> [README](../../README.md#what-you-get); this page is the full reference.
> One command to start, stop and inspect the remote VM desktop, terminal and ledger.

`oracle` drives the Oracle Cloud VM's services from any machine that has this
repo. One command, subcommands, no SSH aliases:

```bash
oracle status                  # table of every unit and session
oracle open desktop            # start + enable the GUI desktop and MT5
oracle close desktop           # stop + disable the same five units
oracle restart desktop         # bounce the group
oracle open terminal           # create the persistent tmux workspace
oracle close terminal          # kill it
oracle open all                # desktop + terminal + ledger
oracle close all               # everything in this setup
oracle logs ledger -n 50       # recent journal lines per unit
oracle provision --dry-run     # report drift between this repo and the VM
```

| Target | Resources |
| --- | --- |
| `desktop` | `mt5-xvfb`, `desktop-session`, `mt5-vnc`, `mt5-novnc`, `mt5-terminal` |
| `terminal` | persistent tmux session `oracle` |
| `ledger` | `market-ledger` |
| `all` | all three, in that order |

The target map is `manifest/oracle.tsv`; edit it to add a unit or a target.
`all` is computed, so a new target is picked up automatically.

Set it up once:

```bash
bash bootstrap.sh   # choose 8 for the Oracle VM
```

That writes `~/.config/hdf/oracle.conf` (mode 600) and probes reachability. An
unreachable VM never fails the bootstrap, so this is safe on a fresh laptop.

```sh
ORACLE_HOST=my-vm                        # your VM's tailnet MagicDNS name
ORACLE_USER=ubuntu
ORACLE_IDENTITY=$HOME/.ssh/id_ed25519
ORACLE_FALLBACK_IP=203.0.113.10          # used when the tailnet is down
ORACLE_TIMEOUT=15
ORACLE_SETTLE=25
```

The step writes the file with `ORACLE_HOST` and `ORACLE_FALLBACK_IP` empty:
fill in your own VM's name and address, or export them in the environment.
`oracle` refuses to run and says which one is missing until you do.

`ORACLE_HOST`, `ORACLE_FALLBACK_IP`, `ORACLE_USER` and `ORACLE_TIMEOUT` can also
be set in the environment for one invocation; the environment wins over the file.

What it will not do:

- **Touch SSH or Tailscale.** `tailscaled`, `fail2ban`, `ssh` and port 22 are
  protected. The script refuses a manifest row naming them and exits before
  running anything, because blocking those removes the only way back in.
- **Delete firewall rules.** `close` leaves the tailnet rules for 6080 and 8000
  in place; a stopped process cannot listen, so the port is closed anyway and
  `open` stays idempotent.
- **Stop being reachable when you close `terminal`.** `terminal` means the tmux
  workspace, not network access.

`close` runs `systemctl disable --now`, so the machine stays closed across a
reboot; `open` re-enables. Every systemd call is `--no-block` and the command
then waits for the whole group in one round trip, because `desktop-session`
(XFCE under `dbus-launch`) ignores `SIGTERM` and systemd's default 90-second
stop timeout would otherwise stall a six-unit group for minutes.

On the VM, that same behaviour needs one drop-in so the stop is prompt:

```ini
# /etc/systemd/system/desktop-session.service.d/timeout.conf
[Service]
TimeoutStopSec=10
KillMode=mixed
```

Apply it once after building the VM; without it `close` and `restart` still work
but warn that not every unit settled within `ORACLE_SETTLE`.

## Tracked VM config: `oracle provision`

The units and helper scripts above are the VM's *behaviour*, so they live in this
repo rather than only on the machine:

```text
manifest/vm.tsv                       source -> remote path, mode, owner, note
configs/vm/systemd/*.service          the six units
configs/vm/systemd/*.service.d/       the timeout and cgroup drop-ins
configs/vm/home/*.sh                  desktop-session.sh, novnc.sh
configs/vm/home/.config/xfce4/        panel layout, helpers.rc
configs/vm/home/.config/mimeapps.list default handlers
configs/vm/usr/local/bin/brave        Brave launcher
configs/vm/usr/share/                 Brave menu entry and XFCE helper
```

Writable roots: `/etc/systemd/system`, `/home/ubuntu`, `/usr/local/bin`,
`/usr/share/applications`, `/usr/share/xfce4/helpers`. A manifest row pointing
anywhere else is rejected at load time.

`oracle provision` compares the VM against those files and reports one state per
row:

| State | Meaning |
| --- | --- |
| `same` | bytes match; nothing to do |
| `differs` | file exists but differs; the unified diff is printed |
| `absent` | file missing on the VM; `--yes` creates it |
| `orphan` | file on the VM in a managed root that the manifest does not name |

```bash
oracle provision                  # report only, exit 1 if anything is not `same`
oracle provision --dry-run        # same report, writes nothing, still reads the VM
oracle provision --yes            # write the differing/absent rows
```

Limits that are deliberate:

- **Never deletes.** An `orphan` is printed and left alone; a VM legitimately
  runs units this repo does not own, and nothing acts on that list.
- **Never restarts.** `--yes` runs `systemctl daemon-reload` once, if a unit was
  written. New config takes effect on the unit's next start, so a push cannot
  interrupt a running MT5 session.
- **Writes atomically.** Each file goes to a temp file in the same directory,
  gets its mode and owner, then is renamed into place, so a dropped connection
  leaves the old unit intact instead of a half-written one.
- **Untracked on purpose.** `~/.vnc/passwd` (a secret) and `/opt/market-ledger`
  (application state, not configuration) are not in the manifest.
- **Untracked installer output.** `/usr/local/bin` and `/usr/share/applications`
  are not scanned for orphans: every package and installer drops files there,
  and those rows would bury the six that matter.

## Desktop notes

Four things about this desktop are not obvious, and each cost real time to find:

- **The session is a real logind session.** `desktop-session.service` carries
  `PAMName=login`, so `pam_systemd` exports `XDG_RUNTIME_DIR`, `XDG_SESSION_ID`
  and a `DBUS_SESSION_BUS_ADDRESS` that points at the systemd user bus.
  `desktop-session.sh` execs `startxfce4` on that bus and falls back to
  `dbus-launch` only when there is none, logging the fact, because that branch
  means portals, polkit and snap apps are degraded.
- **A stop has to clear the session scope itself.** PAM puts the session's
  processes in `user.slice/user-1001.slice/session-<id>.scope`, which is not
  inside this unit's cgroup, so `systemctl stop` leaves xfwm4, the panel,
  Thunar, ssh-agent and xiccd alive there and logind keeps the session in
  `State=closing`. `desktop-session-stop.sh` (run as root via the unit's `+`
  prefix, because `cgroup.kill` is root-only) reads the id the session recorded
  in `/run/desktop-session/session-id` and clears that scope. Without it every
  restart leaks a session and its processes.
- **App search is the Whisker Menu** (`xfce4-whiskermenu-plugin`), panel plugin
  15, left of the Applications menu. Without it the panel has only
  `applicationsmenu`, which has no search field. `Super+Space` also opens it.
- **Brave runs from the official arm64 tarball, not the snap.** The snap could
  not start before the session fix: snapd refused to create
  `snap.brave.brave`'s own scope ("is not a snap cgroup for tag
  snap.brave.brave") because the desktop ran in an undelegated system cgroup.
  The tarball build has no such requirement and is checksum-verified, so it
  stays. Its launcher is `/usr/local/bin/brave`, which passes `--no-sandbox`
  because the user-namespace sandbox is unavailable in this nested VM.

**Packages the session needs and the manifest cannot express** (`vm.tsv` tracks
files, not packages): `xdg-desktop-portal`, `xdg-desktop-portal-gtk` for file
pickers and "Open with", `xfce-polkit` for privilege prompts, `pkexec` for the
polkit client. `xfce-polkit` is preferred over `mate-polkit`'s agent, which
cannot register here because it requires `org.gnome.SessionManager`; the mate
agent is hidden by `~/.config/autostart/polkit-mate-authentication-agent-1.desktop`.

**No audio and no 3D, by design.** The instance has no sound card
(`/proc/asound/cards` is empty) and its `Virtio 1.0 GPU` has no 3D engine
(`glxinfo`: `llvmpipe`, `Accelerated: no`). `snd-dummy` would make a card appear
that only ever produces silence, which is worse than an honest absence. VNC
carries no audio either. See the architecture spec for the full reasoning.

`bash bootstrap.sh   # choose 8 for the Oracle VM` runs the provision step after the reachability
probe, so a working laptop brings a rebuilt VM to the expected state in one
command. Drift is reported as a warning and never fails the bootstrap.


`hdf` has the same actions under its **oracle** entry.
