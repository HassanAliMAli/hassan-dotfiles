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
  # Publish the session environment before any user unit can be activated.
  # Units started later by the user manager (xdg-desktop-portal-gtk,
  # xfce4-notifyd) inherit its environment, not this shell's. Without this they
  # come up with no DISPLAY and die with "cannot open display: ", which is what
  # kept the portal and the notification daemon from starting at all.
  dbus-update-activation-environment --systemd \
    DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_ID \
    XDG_SESSION_CLASS XDG_DATA_DIRS XDG_RUNTIME_DIR 2>/dev/null || true

  # Record the session id for desktop-session-stop.sh. PAM moves this process
  # into session-<id>.scope, which is outside the unit's own cgroup, so a stop
  # cannot reach it by cgroup alone; the scope has to be named.
  if [ -n "${RUNTIME_DIRECTORY:-}" ] && [ -n "${XDG_SESSION_ID:-}" ]; then
    printf '%s\n' "$XDG_SESSION_ID" > "$RUNTIME_DIRECTORY/session-id" 2>/dev/null || true
  fi

  exec startxfce4
fi

# No user bus. Logged, not silent: this branch means the PAM session is not
# being created and everything that depends on it (portals, polkit, snap) is
# degraded. It exists so the desktop still comes up.
logger -t desktop-session "no user bus (DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:-unset}); falling back to dbus-launch"
export DBUS_SESSION_BUS_ADDRESS=$(dbus-launch --sh-syntax | grep -o "unix:abstract[^,]*")
exec dbus-launch --exit-with-session startxfce4
