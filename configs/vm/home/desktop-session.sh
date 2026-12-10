#!/bin/bash
export DISPLAY=:99
export XDG_SESSION_TYPE=x11
export XDG_CURRENT_DESKTOP=XFCE
export DBUS_SESSION_BUS_ADDRESS=$(dbus-launch --sh-syntax | grep -o "unix:abstract[^,]*")
exec dbus-launch --exit-with-session startxfce4
