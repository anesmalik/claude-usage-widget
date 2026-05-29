#!/usr/bin/env bash
# Runs in background, refreshes stats cache every 60 seconds.
CACHE=/tmp/claude-stats.cache
while true; do
    python3 ~/.config/conky/claude-stats-conky.sh > "$CACHE" 2>/dev/null
    sleep 60
done
