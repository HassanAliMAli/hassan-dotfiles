# Desktop session architecture: a real logind session instead of `dbus-launch`

Date: 2026-12-10
Status: approved (user delegated the approach choice)

## Intent

The VM's desktop works, but it is built on a session model that is wrong in a way
that keeps costing real time. XFCE is started under a hand-rolled
`dbus-launch` from a plain systemd service, so:

- the session has no `logind` session, no `XDG_RUNTIME_DIR`, and no
  `SESSION_MANAGER`;
- `systemctl --user` and anything that activates a user unit (portals, polkit
  agents, notification services) cannot reach the desktop's bus;
- every restart leaks a `dbus-daemon` and leaves a stale session behind —
  six sessions and three session buses have accumulated today;
- snap apps refuse to start at all (`is not a snap cgroup for tag
  snap.brave.brave`), which is why Brave had to be moved off the snap.

The last one was fixed by sidestepping the snap. This design fixes the cause.

## Goals

1. The desktop runs inside a real `logind` session, so `XDG_RUNTIME_DIR`,
   `XDG_SESSION_ID` and `DBUS_SESSION_BUS_ADDRESS` are set by PAM and point at
   the systemd user bus.
2. Restarting the desktop leaves no orphaned `dbus-daemon` and no stale session.
3. XDG desktop portals work: file pickers, "Open with", screenshot and
   screen-cast dialogs stop failing silently.
4. A polkit agent runs, so a GUI app that needs privilege shows a password
   dialog instead of failing.
5. Everything above survives a rebuild of the VM from `manifest/vm.tsv`.

## Non-goals

- **Wayland.** `Xvfb` + `x11vnc` is the remote-access path, and x11vnc cannot
  capture a Wayland compositor. XFCE's Wayland support is also incomplete. X11
  is the correct choice here and stays.
- **3D acceleration.** The instance's GPU is `Virtio 1.0 GPU`, which has no 3D
  engine; `glxinfo` reports `llvmpipe`, `Accelerated: no`. Fixing that requires
  host-side QEMU arguments, and the gain would not reach VNC, which reads the
  framebuffer. MT5's 7% CPU under llvmpipe is acceptable on 2 OCPU.
- **Audio.** There is no sound card (`/proc/asound/cards` is empty) and VNC
  carries no audio. See "Rejected: fake audio" below.
- **Replacing the tarball Brave with the snap again.** Once the session is
  fixed the snap would probably work, but the tarball build already works,
  is checksum-verified, and does not depend on snapd. Churn without benefit.

## Anti-goals

- Breaking MT5. It is the reason the VM exists. Any change that risks the
  terminal staying down is a failure even if the session is "more correct".
- Introducing a session manager dependency that only exists on a full desktop
  install and is absent from this minimal image.
- Making the desktop unable to start when the new pieces are unavailable. A
  missing portal must not stop XFCE from coming up.

## Constraints

- Ubuntu 26.04 aarch64 on `VM.Standard.A1.Flex`, 2 OCPU / 12 GB.
- `mt5-xvfb.service` owns `:99`; `desktop-session` has `Requires=` on it.
- `mt5-vnc`, `mt5-novnc`, `mt5-terminal` all attach to `:99`.
- The desktop must come back after `systemctl restart desktop-session`, which
  is what `oracle restart desktop` runs.
- Files must be trackable in `manifest/vm.tsv`; the manifest loader only accepts
  the five roots it already knows.
- No test suite in the repo. Verification is by running things and reading the
  output.

## Approaches considered

### A. `PAMName=login` on the existing service, drop `dbus-launch`

Add `PAMName=login` to `desktop-session.service` and make
`desktop-session.sh` use the bus PAM hands it instead of creating one with
`dbus-launch`, falling back to `dbus-launch` if no bus is present.

Verified by running a throwaway unit:

```
UID=1001
XDG_SESSION_TYPE=unspecified
DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus
XDG_SESSION_ID=1270
XDG_RUNTIME_DIR=/run/user/1001
```

A real session appears in `loginctl`. This is the whole fix, in two files,
with a fallback that keeps the old behaviour if PAM is unavailable.

**Trade-off:** the session class comes back as `background`, not `user`,
because the process is started by a system service rather than a login. That
does not matter for a headless VM with no seat and no fast-user-switching, and
`XDG_SESSION_CLASS` can be forced in the script if some app ever cares.

### B. Full rewrite: `Type=notify` + session registration + seat handling

Wrap `startxfce4` in a proper session launcher, register with logind, claim
`seat0`, and use `Type=notify` with `sd_notify` so systemd knows when the
session is actually up.

**Trade-off:** more "correct" on paper. But it touches the exact layer that
`Requires=`/`After=` ordering and `Restart=always` depend on, on an image where
`Type=notify` support in `startxfce4` would have to be added by hand. The
remaining gains (a seat, a `user` session class) are worthless on a headless VM
with no physical seat. High risk, no benefit.

### Rejected: fake audio with `snd-dummy`

`snd-dummy` does create a card (`0 [Dummy]: Dummy 1`), and PulseAudio would then
report a sink. But the card is hollow: audio still goes nowhere.

It was rejected because it converts "there is no audio, and you can see that"
into "audio looks configured, but produces silence". That is the failure mode
worth avoiding — it costs an hour of debugging later to learn the device was
never real. If audio is ever needed, the correct route is a PulseAudio TCP
tunnel to the client, which is a separate piece of work.

### Rejected: leave it alone

The desktop works today. But the leaks are real and growing, portals are
missing, and every future snap-based tool will hit the same wall. Cheap to fix
now, more expensive later.

## Design

### `desktop-session.service`

```ini
[Service]
Type=simple
User=ubuntu
PAMName=login                      # creates a logind session: XDG_RUNTIME_DIR,
                                   # XDG_SESSION_ID and the user bus come from PAM
Environment=DISPLAY=:99
Environment=XDG_SESSION_TYPE=x11
Environment=XDG_CURRENT_DESKTOP=XFCE
ExecStart=/home/ubuntu/desktop-session.sh
Restart=always
RestartSec=5
```

`PAMName=login` is what makes `pam_systemd` run. Everything else is unchanged,
so `Requires=`/`After=`/`Restart=` behave exactly as they do now.

### `desktop-session.sh`

The only behavioural change: use the bus that already exists, and fall back to
creating one if it does not.

```sh
# PAM hands the session the systemd user bus. Use it: a second dbus-daemon is
# what leaked on every restart, and it is also why user units (portals, polkit)
# could never activate. Fall back only when there is no bus at all, so the
# desktop still comes up if PAM ever stops providing one.
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ] || [ ! -S "${XDG_RUNTIME_DIR:-/nonexistent}/bus" ]; then
  log to journal that the fallback was taken
  export DBUS_SESSION_BUS_ADDRESS=$(dbus-launch --sh-syntax | grep -o "unix:abstract[^,]*")
  exec dbus-launch --exit-with-session startxfce4
fi
exec startxfce4
```

Two details that matter:

- **`XDG_SESSION_TYPE` must be re-exported by the script.** PAM sets it to
  `unspecified`, which overrides the unit's `Environment=`. The script runs
  after PAM, so `export XDG_SESSION_TYPE=x11` there is the one that wins.
- **The fallback branch logs.** A silent fallback would hide a regression in
  exactly the thing this change is meant to fix.

### New packages

| Package | Why |
| --- | --- |
| `xdg-desktop-portal` | the portal service itself |
| `xdg-desktop-portal-gtk` | the GTK backend XFCE uses |
| `xfce-polkit` | polkit authentication agent for XFCE |

`xdg-desktop-portal` will start on demand over the user bus once the session is
real. Nothing starts it explicitly.

### One-time cleanup

Six stale sessions and three `dbus-daemon --session` processes exist now.
After the change, restarts stop creating them, but the existing ones need
removing once:

- terminate every session whose class is `user` and whose leader is a zombie or
  not the current desktop;
- kill the two `dbus-daemon --session` processes that are not
  `--address=systemd:`.

The system bus (`--system`) and the user manager's bus are never touched.

### Tracking

`desktop-session.service` and `desktop-session.sh` are already in
`manifest/vm.tsv`. No new manifest entries are needed. The package list is not
tracked by the manifest (it tracks files, not packages) and is documented in the
README instead, as the rest of the VM's package dependencies already are.

## Migration and rollback

Migration is `systemctl daemon-reload && systemctl restart desktop-session`.

Rollback is restoring the two files and restarting. Both are in git history and
the current versions are byte-identical to what `manifest/vm.tsv` holds, so
`git revert` plus `oracle provision --yes` restores the old behaviour.

The riskiest moment is the restart: if `startxfce4` fails to come up, `mt5-vnc`
and `mt5-novnc` have nothing to serve, and the terminal service has no display.
Mitigation: verify over a second SSH connection that XFCE, the panel and the VNC
endpoints are back, and keep the pre-change files on the VM as `.bak` for the
duration of the change.

## Verification

Every item is a command whose output is read, not a claim:

1. `loginctl list-sessions` shows exactly one session for `ubuntu` after a
   restart, and no `background` leftovers.
2. `pgrep -c 'dbus-daemon.*--session'` is 1 (the systemd one), and stays 1
   across three restarts.
3. In a process inside the session: `XDG_RUNTIME_DIR=/run/user/1001`,
   `XDG_SESSION_ID` set, `DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus`.
4. `systemctl --user is-system-running` is `running` from inside the session.
5. `xdg-desktop-portal` activates on demand: launch Brave, open a file dialog,
   confirm no `Failed to connect` in the journal.
6. A polkit prompt appears: run `pkexec true` under `DISPLAY=:99` and confirm an
   authentication window appears rather than an error.
7. All six units active; `noVNC` 200; Ledger 200.
8. MT5 is still running and its window still exists after the restart.
9. `oracle provision` reports 16/16 `same`.
10. Three consecutive `systemctl restart desktop-session` cycles leave the
    session and bus counts unchanged.

## What is left to the builder

- The exact PAM service name to use if `login` turns out to be unavailable on
  this image (`system-auth` is the alternative).
- Whether `XDG_SESSION_CLASS=user` needs forcing; decide from whether any
  portal complains.
- Whether `xfce-polkit` needs an autostart entry or the package ships one.
- How to identify the stale sessions safely during the one-time cleanup
  without terminating the live one.

## Decisions made while building

**PAM service name: `login`.** It works on this image, verified with both a
`systemd-run --property=PAMName=login` probe and a real oneshot unit file.
Both produced `XDG_RUNTIME_DIR=/run/user/1001`,
`DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus` and an
`XDG_SESSION_ID`. `system-auth` was not needed.

**`XDG_SESSION_CLASS` did not need forcing.** The design predicted
`background`; the real service unit produces `user`, because PAM's `login`
stack with a `User=` service registers a user session rather than a
background one. No portal complained, so nothing sets it explicitly.

**The session environment has to be published, or user units cannot start.**
This was the missing piece the design did not anticipate. The desktop itself
worked, but `xdg-desktop-portal-gtk` and `xfce4-notifyd` are activated by the
*user manager*, whose environment is not the session shell's, so both died
with `cannot open display: ` and the portal then failed with
`Timeout was reached` waiting for its backend. `desktop-session.sh` now calls
`dbus-update-activation-environment --systemd` for `DISPLAY`,
`XDG_CURRENT_DESKTOP`, `XDG_SESSION_TYPE`, `XDG_SESSION_ID`,
`XDG_SESSION_CLASS`, `XDG_DATA_DIRS` and `XDG_RUNTIME_DIR` before
`exec startxfce4`. After that the portal reports 19 interfaces including
`FileChooser`, and the notification daemon answers on the bus.

**`PAMName=login` introduces a stop-time leak that the unit has to handle.**
PAM moves the session's processes into
`user.slice/user-1001.slice/session-<id>.scope`, which is *outside* the unit's
own cgroup, so `systemctl stop` only kills the main process. xfwm4, the panel,
Thunar, ssh-agent and xiccd stayed alive in the old scope and logind kept that
session in `State=closing` forever. Measured: 13 sessions and 5 stale
`xfce-polkit` processes after a handful of restarts. Neither
`KillMode=control-group` nor `loginctl terminate-session` fixes it.

`desktop-session-stop.sh` does, via `ExecStopPost`, three details mattering:
- it runs with the unit's `+` prefix, because `cgroup.kill` is `root:root`
  and `ExecStopPost` otherwise inherits `User=ubuntu` — the first attempt
  failed silently for exactly this reason;
- it takes the session id from `/run/desktop-session/session-id`, written by
  the session itself (`RuntimeDirectory`), so it can never clear a scope that
  is not this unit's;
- it polls `wc -l < cgroup.procs` rather than `[ -s cgroup.procs ]`, because
  cgroup pseudo-files always report size 0, which made the first version's
  confirmation loop a no-op and produced false "still has N processes"
  warnings.

Verified: three consecutive restarts, `old_leftovers=0`, sessions steady at
3, one session bus, one `xfce-polkit`, and the stop log reading
`stopped session N (scope cleared)`.

**The polkit agent is `xfce-polkit`, and the mate one is hidden.**
`polkit-mate-authentication-agent-1` cannot register here at all: it needs
`org.gnome.SessionManager`, which an XFCE session does not provide, and it
fails with `Failed to register client`. `xfce-polkit` is installed, ships
`/etc/xdg/autostart/xfce-polkit.desktop`, and registers. The mate agent is
hidden with a `Hidden=true` override in
`~/.config/autostart/polkit-mate-authentication-agent-1.desktop` rather than
by editing the packaged file — the system file was restored byte-for-byte and
`dpkg -V` is clean.

**`pkexec` had to be installed separately** (`polkitd` alone does not ship
it), so the polkit client the verification step uses actually exists.

**Cleanup used `cgroup.kill`, not `loginctl terminate-session`.** The latter
reports success while leaving the scope's processes alive and the session
listed, because the session is already `closing`. Writing `1` to the scope's
`cgroup.kill` is what actually empties it. The one-time cleanup kept the live
desktop scope and the `manager`-class user manager, clearing everything else,
and finished at 2 sessions.
