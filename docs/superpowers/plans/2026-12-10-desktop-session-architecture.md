# Desktop Session Architecture Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the hand-rolled `dbus-launch` session with a real `logind` session so the desktop stops leaking buses and stale sessions, and user-bus services (portals, polkit) can work.

**Architecture:** `desktop-session.service` gains `PAMName=login`, which makes `pam_systemd` create a logind session and export `XDG_RUNTIME_DIR`, `XDG_SESSION_ID` and a `DBUS_SESSION_BUS_ADDRESS` pointing at the systemd user bus. `desktop-session.sh` uses that bus when present and falls back to `dbus-launch` when it is not, logging which branch it took. Portals and a polkit agent are installed as packages; nothing starts them explicitly.

**Tech Stack:** systemd (service unit, `systemd-run` for probes), PAM (`pam_systemd`), bash, `loginctl`, `dbus-daemon`, APT.

**Spec:** `docs/superpowers/specs/2026-12-10-desktop-session-architecture-design.md`

## Global Constraints

- MT5 must keep running. Every change is applied with `mt5-terminal` health checked before and after.
- The desktop must recover from `systemctl restart desktop-session`; if XFCE does not come up, `mt5-vnc`, `mt5-novnc` and `mt5-terminal` have nothing to serve, and the rollback is restore-the-two-files-and-restart.
- `desktop-session.service` and `desktop-session.sh` are tracked in `manifest/vm.tsv` already; every edit must end with 16/16 rows `same`.
- No `snd-dummy`, no virgl, no Wayland. Those are rejected in the spec and must not creep in.
- Verification is by running commands against the live VM and reading their output. No test suite exists and AGENTS.md makes testing opt-in.
- Every `.bak` file created on the VM during this work is removed before the last task commits.
- All shell must pass `bash -n`; `shellcheck` if available.

## Review Focus

- **`PAMName=login` on a service that has `Requires=` and `Restart=always`** — if PAM fails, systemd restarts the unit into a loop and the desktop never comes up. The first task must prove the unit starts *and* stays up before any script change lands.
- **`XDG_SESSION_TYPE=unspecified` from PAM overriding `Environment=`** — verified in the design's probe. The script must re-export `x11` or x11vnc/portal behaviour can change.
- **The fallback branch silently masking the fix** — if `dbus-launch` runs, this whole change did nothing. It must log loudly.
- **Stale-session cleanup killing the live session** — the cleanup identifies sessions by class and leader liveness; getting it wrong logs out the desktop being used. Must run with the live session id captured first and skip it by id, not by pattern.
- **Restart storms** — `Restart=always` + a broken `ExecStart` gives a loop that buries the journal. Probe with `systemd-run` first (as the design did) so the real unit is not the thing being tested.

---

### Task 1: Prove `PAMName=login` works in a separate unit

**Files:**
- None on the repo. Creates a throwaway unit on the VM.

**Interfaces:**
- Consumes: nothing.
- Produces: a decision on whether `PAMName=login` is usable on this image, and the exact env vars it provides (`XDG_RUNTIME_DIR`, `XDG_SESSION_ID`, `DBUS_SESSION_BUS_ADDRESS`).

- [ ] **Step 1: Run a probe unit that prints the session environment**

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system 'bash -s' <<'REMOTE'
sudo -n tee /tmp/pamprobe.sh >/dev/null <<'EOF'
#!/bin/sh
{
  echo "UID=$(id -u)"
  env | grep -E '^(XDG_RUNTIME_DIR|DBUS_SESSION_BUS_ADDRESS|XDG_SESSION_ID|XDG_SESSION_TYPE)=' | sort
  echo "SESSIONS:"
  /usr/bin/loginctl list-sessions --no-legend
} > /tmp/pamprobe.out 2>&1
EOF
sudo -n chmod 755 /tmp/pamprobe.sh
sudo -n systemd-run --unit=pam-probe --property=PAMName=login --property=User=ubuntu \
  --collect /tmp/pamprobe.sh
sleep 8
sudo -n cat /tmp/pamprobe.out
sudo -n systemctl reset-failed pam-probe 2>/dev/null
REMOTE
```

Expected: `XDG_RUNTIME_DIR=/run/user/1001`, `DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus`, an `XDG_SESSION_ID`, and a new `background` row in `loginctl list-sessions`. `XDG_SESSION_TYPE` will read `unspecified` — that is the detail that forces the re-export in Task 2.

- [ ] **Step 2: Confirm a *service* unit (not `systemd-run`) behaves the same**

`systemd-run` sets some things itself. Repeat with a real unit file:

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system 'bash -s' <<'REMOTE'
sudo -n tee /etc/systemd/system/pam-probe.service >/dev/null <<'EOF'
[Unit]
Description=pam probe
[Service]
Type=oneshot
User=ubuntu
PAMName=login
ExecStart=/tmp/pamprobe.sh
EOF
sudo -n systemctl daemon-reload
sudo -n systemctl start pam-probe.service
sleep 3
sudo -n cat /tmp/pamprobe.out
sudo -n systemctl reset-failed pam-probe.service
sudo -n rm -f /etc/systemd/system/pam-probe.service /tmp/pamprobe.sh /tmp/pamprobe.out
sudo -n systemctl daemon-reload
REMOTE
```

Expected: same env vars. If `DBUS_SESSION_BUS_ADDRESS` is now **absent**, the design's assumption is wrong and Task 2's fallback becomes the primary path — stop and re-open the design before continuing.

---

### Task 2: Switch the script to the session bus

**Files:**
- Modify: `configs/vm/home/desktop-session.sh`

**Interfaces:**
- Consumes: the env vars proven in Task 1.
- Produces: a `desktop-session.sh` that execs `startxfce4` directly when a real session bus exists, and only falls back to `dbus-launch` when it does not. The fallback writes one `logger` line.

- [ ] **Step 1: Rewrite the script**

```sh
#!/bin/bash
export DISPLAY=:99

# PAM sets XDG_SESSION_TYPE=unspecified, which beats the unit's Environment=.
# XFCE, x11vnc and xdg-desktop-portal all branch on this, so the value set here
# is the one that counts.
export XDG_SESSION_TYPE=x11
export XDG_CURRENT_DESKTOP=XFCE

# Snap apps install their .desktop entries under /var/lib/snapd/desktop.
# Without this on the data path the XFCE menu cannot see them at all.
export XDG_DATA_DIRS="/var/lib/snapd/desktop:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"

# PAM hands the session the systemd user bus. Use it: a second dbus-daemon is
# what leaked on every restart, and it is also why user units (portals, polkit)
# could never be activated.
if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] && [ -S "${XDG_RUNTIME_DIR:-/nonexistent}/bus" ]; then
  exec startxfce4
fi

# No user bus. Logged, not silent: this branch means the PAM session is not
# being created and everything that depends on it (portals, polkit, snap) is
# degraded. It exists so the desktop still comes up.
logger -t desktop-session "no user bus (DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:-unset}); falling back to dbus-launch"
export DBUS_SESSION_BUS_ADDRESS=$(dbus-launch --sh-syntax | grep -o "unix:abstract[^,]*")
exec dbus-launch --exit-with-session startxfce4
```

- [ ] **Step 2: Check it parses, then copy it to the VM**

```bash
cd ~/Desktop/coding/hassan-dot-files
bash -n configs/vm/home/desktop-session.sh && echo "syntax OK"
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system \
  'sudo -n cp /home/ubuntu/desktop-session.sh /home/ubuntu/desktop-session.sh.pre-pam && echo backed-up'
```

Expected: `syntax OK`, `backed-up`. The script is pushed by `oracle provision --yes` in Task 3, not by hand, so the repo and the VM cannot diverge.

- [ ] **Step 3: Commit**

```bash
git add configs/vm/home/desktop-session.sh
git commit -m "fix(vm): use the PAM session bus instead of dbus-launch

A second dbus-daemon leaked on every desktop restart and user units could
never activate, because XFCE ran under a hand-rolled dbus-launch from a
plain systemd service. Use the bus PAM provides and fall back (loudly)
only when there is none."
```

---

### Task 3: Apply `PAMName=login` and restart

**Files:**
- Modify: `configs/vm/systemd/desktop-session.service`

**Interfaces:**
- Consumes: Task 2's script.
- Produces: a unit with `PAMName=login`, applied to the VM together with the script in one provision run.

- [ ] **Step 1: Add `PAMName=login` to the unit**

```ini
[Service]
Type=simple
User=ubuntu
# Creates a real logind session: pam_systemd exports XDG_RUNTIME_DIR,
# XDG_SESSION_ID and a DBUS_SESSION_BUS_ADDRESS pointing at the systemd user
# bus. Without it the session has no runtime dir and user units cannot be
# activated, which is what made portals and snap apps fail.
PAMName=login
Environment=DISPLAY=:99
Environment=XDG_SESSION_TYPE=x11
Environment=XDG_CURRENT_DESKTOP=XFCE
ExecStart=/home/ubuntu/desktop-session.sh
Restart=always
RestartSec=5
```

- [ ] **Step 2: Provision both files at once**

```bash
cd ~/Desktop/coding/hassan-dot-files
oracle provision 2>&1 | grep -E '^(differs|absent)'          # expect 2 rows
oracle provision --yes </dev/null 2>&1 | grep -E '^\[info\] wrote'
oracle provision 2>&1 | grep -cE '^same'                     # expect 16
```

Expected: two rows reported, two `wrote` lines, then `16`.

- [ ] **Step 3: Restart and verify the session is real**

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system 'bash -s' <<'REMOTE'
sudo -n systemctl daemon-reload
sudo -n systemctl restart desktop-session
sleep 32
echo "unit:      $(systemctl is-active desktop-session)"
echo "restarts:  $(systemctl show desktop-session -p NRestarts --value)"
echo "sessions:"
loginctl list-sessions --no-legend
PID=$(pgrep -n xfce4-session)
echo "session env:"
tr '\0' '\n' < /proc/$PID/environ | grep -E '^(XDG_RUNTIME_DIR|XDG_SESSION_ID|DBUS_SESSION_BUS_ADDRESS|XDG_SESSION_TYPE)='
echo "session daemons: $(pgrep -c -f 'dbus-daemon.*--session')"
echo "panel: $(pgrep -c xfce4-panel)  whisker: $(pgrep -c -f libwhiskermenu.so)"
REMOTE
```

Expected: `active`, `NRestarts=0`, `DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus`, `XDG_SESSION_TYPE=x11`, session daemons `1`.

- [ ] **Step 4: Verify the fallback was not taken**

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system \
  'sudo -n journalctl -t desktop-session -n 20 --no-pager; echo "---"; sudo -n journalctl -u desktop-session -n 20 --no-pager | grep -c "SESSION_MANAGER"'
```

Expected: no `no user bus` line. A `SESSION_MANAGER` warning count of 0 means XFCE found a session manager; >0 is acceptable *only* if the bus is the systemd one — record which.

- [ ] **Step 5: Rollback if the desktop is down**

If XFCE is not up after two restarts:

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system \
  'sudo -n cp /home/ubuntu/desktop-session.sh.pre-pam /home/ubuntu/desktop-session.sh
   sudo -n systemctl daemon-reload && sudo -n systemctl restart desktop-session && sleep 30
   systemctl is-active desktop-session; pgrep -c xfce4-session'
```

Then revert the two files in git and `oracle provision --yes`.

- [ ] **Step 6: Commit**

```bash
git add configs/vm/systemd/desktop-session.service
git commit -m "fix(vm): create a real logind session for the desktop

PAMName=login makes pam_systemd export XDG_RUNTIME_DIR, XDG_SESSION_ID and
the user bus address. The unit keeps Requires=/After=/Restart= unchanged."
```

---

### Task 4: Install portals and the polkit agent

**Files:**
- None in the repo. Installs packages on the VM; documents them in `README.md` (Task 6).

**Interfaces:**
- Consumes: the real session from Task 3 — portals cannot activate without a user bus.
- Produces: `xdg-desktop-portal`, `xdg-desktop-portal-gtk`, `xfce-polkit` installed and reachable over the user bus.

- [ ] **Step 1: Install**

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system \
  'sudo -n DEBIAN_FRONTEND=noninteractive apt-get install -y -q xdg-desktop-portal xdg-desktop-portal-gtk xfce-polkit 2>&1 | tail -4'
```

Expected: all three install without unmet dependencies. If `xfce-polkit` is not in Ubuntu 26.04's archive, use `policykit-1-gnome` and record the substitution.

- [ ] **Step 2: Verify the portal activates on the user bus**

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system 'bash -s' <<'REMOTE'
PID=$(pgrep -n xfce4-session)
export XDG_RUNTIME_DIR=/run/user/1001
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus
systemctl --user is-system-running
systemctl --user start xdg-desktop-portal.service 2>&1 | head -2
sleep 4
echo "portal:      $(systemctl --user is-active xdg-desktop-portal)"
echo "portal-gtk:  $(systemctl --user is-active xdg-desktop-portal-gtk)"
echo "procs:       $(pgrep -c xdg-desktop-portal)"
echo "polkit agent: $(pgrep -c -f 'xfce-polkit|polkit-gnome')"
REMOTE
```

Expected: `running`, `portal: active`, `portal-gtk: active`, agent count ≥ 1 once XFCE autostarts it. If the polkit agent is not running, add it to the XFCE autostart (`~/.config/autostart/`) and re-check — it ships no autostart file on this image.

- [ ] **Step 3: Verify a real portal client works**

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system 'bash -s' <<'REMOTE'
export DISPLAY=:99
export XDG_RUNTIME_DIR=/run/user/1001
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus
echo "OpenURI handler:"
timeout 8 gdbus call --session --dest org.freedesktop.portal.Desktop \
  --object-path /org/freedesktop/portal/desktop \
  --method org.freedesktop.portal.OpenURI.GetVersion 2>&1 | head -2
echo "journal errors in last 2 min:"
sudo -n journalctl --since '-2 min' --no-pager 2>/dev/null | grep -ci 'portal.*fail'
REMOTE
```

Expected: a version number (or a clean DBus error naming a missing method, not `ServiceUnknown`). `ServiceUnknown` means the portal is not on this bus — that is a Task 3 regression, not a portal problem.

---

### Task 5: One-time cleanup of leaked sessions and buses

**Files:**
- None. VM only.

**Interfaces:**
- Consumes: the single-session state from Task 3.
- Produces: one session bus and one `ubuntu` session, with no zombie leaders.

- [ ] **Step 1: Capture the live session id and list the stale ones**

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system 'bash -s' <<'REMOTE'
live=$(loginctl list-sessions --no-legend | awk '$3=="ubuntu" && $5!="background"{print $1; exit}')
echo "live=$live"
for s in $(loginctl list-sessions --no-legend | awk '$3=="ubuntu"{print $1}'); do
  cls=$(loginctl show-session "$s" -p Class --value)
  ldr=$(loginctl show-session "$s" -p Leader --value)
  st=$(ps -o stat= -p "$ldr" 2>/dev/null | head -c1)
  echo "  $s class=$cls leader=$ldr state=${st:-gone}"
done
REMOTE
```

Expected: one session with `class=user` or `background` whose leader is alive — that is the live one. Everything else is stale.

- [ ] **Step 2: Terminate stale sessions by id, never by pattern**

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system 'bash -s' <<'REMOTE'
live=$(loginctl list-sessions --no-legend | awk '$3=="ubuntu"{print $1}' | head -1)
for s in $(loginctl list-sessions --no-legend | awk '$3=="ubuntu"{print $1}'); do
  [ "$s" = "$live" ] && { echo "keep $s"; continue; }
  echo "terminate $s"
  sudo -n loginctl terminate-session "$s" 2>&1 | head -1
done
sleep 5
echo "remaining: $(loginctl list-sessions --no-legend | wc -l)"
loginctl list-sessions --no-legend
REMOTE
```

Expected: only the live session remains. If the live one was terminated by mistake, `systemctl restart desktop-session` brings the desktop back.

- [ ] **Step 3: Remove the leaked non-systemd session buses**

Only daemons without `--address=systemd:` are leaks; the user manager's bus must survive.

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system 'bash -s' <<'REMOTE'
pgrep -af 'dbus-daemon.*--session' | grep -v -- '--address=systemd:'
for p in $(pgrep -f 'dbus-daemon.*--session' | while read -r p; do
    tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null | grep -q -- '--address=systemd:' || echo $p
  done); do
  echo "kill $p"; sudo -n kill "$p" 2>&1
done
sleep 3
echo "remaining session buses: $(pgrep -c -f 'dbus-daemon.*--session')"
pgrep -af 'dbus-daemon.*--session' | cut -c1-110
REMOTE
```

Expected: exactly one line, the one containing `--address=systemd:`.

- [ ] **Step 4: Prove restarts no longer leak**

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system 'bash -s' <<'REMOTE'
for i in 1 2 3; do
  sudo -n systemctl restart desktop-session
  sleep 30
  echo "restart $i: unit=$(systemctl is-active desktop-session) sessions=$(loginctl list-sessions --no-legend | wc -l) buses=$(pgrep -c -f 'dbus-daemon.*--session') panel=$(pgrep -c xfce4-panel)"
done
REMOTE
```

Expected: three identical lines with `active`, `sessions=1`, `buses=1`, `panel=1`. Any growth is a fail — the leak is still there.

---

### Task 6: Document, verify the whole system, and open the PR

**Files:**
- Modify: `README.md`
- Modify: `docs/superpowers/specs/2026-12-10-desktop-session-architecture-design.md` (record what the builder decided)

**Interfaces:**
- Consumes: everything above.
- Produces: a README that explains the session model and the three packages, and a verified end state.

- [ ] **Step 1: Verify every acceptance criterion in one pass**

```bash
# repo side
cd ~/Desktop/coding/hassan-dot-files
bash -n configs/vm/home/desktop-session.sh && echo "sh ok"
oracle provision 2>&1 | grep -cE '^same'            # expect 16

# vm side
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system 'bash -s' <<'REMOTE'
echo "units:"
for u in mt5-xvfb desktop-session mt5-vnc mt5-novnc mt5-terminal market-ledger; do
  printf "  %-18s %s\n" "$u" "$(systemctl is-active $u)"
done
echo "session: sessions=$(loginctl list-sessions --no-legend | wc -l) buses=$(pgrep -c -f 'dbus-daemon.*--session')"
echo "mt5 window: $(DISPLAY=:99 xdotool search --name 'MetaTrader' 2>/dev/null | wc -l)"
echo "noVNC:  $(curl -s -o /dev/null -m 10 -w '%{http_code}' http://127.0.0.1:6080/vnc.html)"
echo "Ledger: $(curl -s -o /dev/null -m 10 -w '%{http_code}' http://127.0.0.1:8000/)"
echo "backups left: $(ls /home/ubuntu/*.pre-pam /home/ubuntu/*.bak.* 2>/dev/null | wc -l)"
REMOTE
```

Expected: 16 `same`, six `active`, `sessions=1`, `buses=1`, MT5 window ≥ 1, both `200`. Any `.pre-pam`/`.bak` left over is removed here.

- [ ] **Step 2: Clean up VM backups**

```bash
ssh -i ~/Desktop/private-key.key ubuntu@hassan-cloud-system \
  'ls -1 /home/ubuntu/*.pre-pam /home/ubuntu/*.bak.* 2>/dev/null; sudo -n rm -f /home/ubuntu/desktop-session.sh.pre-pam /home/ubuntu/desktop-session.sh.bak.* /home/ubuntu/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml.bak.* 2>/dev/null; echo cleaned'
```

- [ ] **Step 3: Document in the README**

Add to the "Desktop notes" section:

```markdown
- **The session is a real logind session.** `desktop-session.service` carries
  `PAMName=login`, so `pam_systemd` exports `XDG_RUNTIME_DIR`, `XDG_SESSION_ID`
  and a `DBUS_SESSION_BUS_ADDRESS` pointing at the systemd user bus.
  `desktop-session.sh` execs `startxfce4` on that bus and only falls back to
  `dbus-launch` when there is none — logging the fact, because that branch
  means portals, polkit and snap apps are degraded. Before this, each restart
  leaked a `dbus-daemon` and left a stale session behind.
- **Packages the session needs:** `xdg-desktop-portal`, `xdg-desktop-portal-gtk`
  (file pickers, "Open with"), `xfce-polkit` (privilege prompts). They are not
  in `manifest/vm.tsv`; that manifest tracks files.
- **No audio and no 3D, by design.** The instance has no sound card and its
  `Virtio 1.0 GPU` has no 3D engine (`glxinfo`: llvmpipe, `Accelerated: no`).
  `snd-dummy` would make a card appear that produces silence — see the spec for
  why that is worse than an honest absence.
```

- [ ] **Step 4: Record builder decisions in the spec**

Append a "Decisions made while building" section listing: the PAM service name actually used, whether `XDG_SESSION_CLASS` needed forcing, whether `xfce-polkit` shipped an autostart entry, and how stale sessions were identified.

- [ ] **Step 5: Final provision + commit + PR**

```bash
cd ~/Desktop/coding/hassan-dot-files
oracle provision 2>&1 | grep -cE '^same'
git add README.md docs/superpowers/specs/2026-12-10-desktop-session-architecture-design.md docs/superpowers/plans/2026-12-10-desktop-session-architecture.md
git commit -m "docs(vm): describe the desktop's logind session model"
git push -u origin fix/desktop-session-architecture
gh pr create --title "Desktop session architecture: real logind session instead of dbus-launch" --body "$(cat docs/superpowers/plans/pr-body.md)"
```

Expected: PR opens with checks; merge only when `mergeable_state` is `clean`.
