#!/bin/bash
export DISPLAY=:99
export XDG_SESSION_TYPE=x11
export XDG_CURRENT_DESKTOP=XFCE

# Snap apps install their .desktop entries under /var/lib/snapd/desktop.
# Without this on the data path the XFCE menu cannot see them at all.
export XDG_DATA_DIRS="/var/lib/snapd/desktop:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"

# Brave's OWN XDG dirs matter too: its profile lives under $HOME/snap, and
# without the snap path several GTK integrations silently misbehave.
export BAMF_DESKTOP_FILE_HINT=""

export DBUS_SESSION_BUS_ADDRESS=$(dbus-launch --sh-syntax | grep -o "unix:abstract[^,]*")
exec dbus-launch --exit-with-session startxfce4
