#!/usr/bin/env bash
# Resolves the session display environment before launching conky.
# XAUTHORITY has a random suffix on each GNOME login so we find it at runtime.

export DISPLAY=:0
export WAYLAND_DISPLAY=wayland-0
export XAUTHORITY=$(ls /run/user/$(id -u)/.mutter-Xwaylandauth.* 2>/dev/null | head -1)

exec /usr/bin/conky -c /home/anas/.config/conky/claude.conf
