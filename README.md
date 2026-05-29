# Claude Code Usage Widget

A desktop widget built with [Conky](https://github.com/brndnmtthws/conky) that displays real-time Claude Code usage stats on your Linux desktop.

## What it shows

- **Rate limit** — how many of your 400 messages in the current 5-hour window you've used, with a progress bar and reset time
- **Today** — message count, tool calls, and sessions for the current day
- **This week** — messages and tokens over the last 7 days
- **All time** — total messages and sessions

Stats are read directly from Claude Code's local JSONL files (`~/.claude/projects/`) and refreshed every 60 seconds.

> ## ⚠️ Important Limitation
>
> **This widget only tracks Claude Code CLI usage — it does NOT include usage from the claude.ai web interface.**
>
> Stats are read from local files that Claude Code writes on your machine. The web interface stores its data on Anthropic's servers and there is no way for this widget to access it.
>
> Checking `/usage` inside Claude Code will show your real combined usage (CLI + web), but this does **not** update the widget.
>
> **Do not rely on this widget as an accurate measure of your total account usage or remaining rate limit.**

## How it works

The widget is made up of three layers:

**1. Data layer — Python (`claude-stats-conky.sh`)**
Scans all JSONL conversation files that Claude Code writes to `~/.claude/projects/`. Each file is a session; each line is a message. The script walks every message, filters by timestamp, and counts only genuine human prompts (excluding tool results, which are also stored as `user`-type messages but have a `tool_result` content block). It outputs a flat `key=value` file to `/tmp/claude-stats.cache`.

**2. Refresh layer — Bash + systemd (`claude-refresh.sh` / `claude-stats-refresh.service`)**
A background service runs the Python script in a loop every 60 seconds, keeping the cache file up to date without Conky having to spawn a heavy process on every screen refresh.

**3. Display layer — Conky (`claude.conf`)**
Conky reads individual values from the cache file using `grep` and renders them as a transparent overlay on the desktop. It redraws every 15 seconds. A second systemd service (`claude-conky.service`) launches Conky after the display session is ready, resolving the `XAUTHORITY` path dynamically since GNOME regenerates it on each login.

**Why Conky?**
Lightweight, always-on-desktop, and trivial to style. No browser, no Electron, no daemon — just a text renderer that reads a file.

## Requirements

- Linux with a desktop session (X11 or XWayland)
- [Conky](https://github.com/brndnmtthws/conky) — `sudo apt install conky-all`
- Python 3
- systemd (user session)
- Claude Code installed and has been used at least once

## Installation

### 1. Copy the config files

```bash
mkdir -p ~/.config/conky
cp claude.conf claude-conky-launch.sh claude-refresh.sh claude-stats-conky.sh claude-stats.sh ~/.config/conky/
chmod +x ~/.config/conky/claude-conky-launch.sh ~/.config/conky/claude-refresh.sh ~/.config/conky/claude-stats-conky.sh
```

### 2. Install the systemd services

```bash
mkdir -p ~/.config/systemd/user
cp claude-conky.service claude-stats-refresh.service ~/.config/systemd/user/
```

Edit both `.service` files and replace `/home/anas` with your actual home directory path:

```bash
sed -i "s|/home/anas|$HOME|g" ~/.config/systemd/user/claude-conky.service
sed -i "s|/home/anas|$HOME|g" ~/.config/systemd/user/claude-stats-refresh.service
sed -i "s|/home/anas|$HOME|g" ~/.config/conky/claude-conky-launch.sh
sed -i "s|/home/anas|$HOME|g" ~/.config/conky/claude-stats-conky.sh
sed -i "s|/home/anas|$HOME|g" ~/.config/conky/claude-refresh.sh
```

### 3. Enable and start

```bash
systemctl --user daemon-reload
systemctl --user enable --now claude-stats-refresh.service
systemctl --user enable --now claude-conky.service
```

The widget will appear in the top-right corner of your desktop within a few seconds.

## Managing the widget

| Action | Command |
|--------|---------|
| Start | `systemctl --user start claude-conky.service` |
| Stop | `systemctl --user stop claude-conky.service` |
| Restart | `systemctl --user restart claude-conky.service` |
| Check status | `systemctl --user status claude-conky.service` |

## Files

| File | Purpose |
|------|---------|
| `claude.conf` | Conky layout and display configuration |
| `claude-stats-conky.sh` | Python script that reads JSONL files and outputs `key=value` stats |
| `claude-refresh.sh` | Bash loop that refreshes `/tmp/claude-stats.cache` every 60 seconds |
| `claude-conky-launch.sh` | Launch wrapper that resolves the display environment before starting Conky |
| `claude-stats.sh` | Standalone stats script for terminal output |
| `claude-conky.service` | systemd service for the Conky widget process |
| `claude-stats-refresh.service` | systemd service for the background stats refresher |

## Customisation

- **Position** — change `alignment`, `gap_x`, `gap_y` in `claude.conf`
- **Rate limit** — update `PLAN_LIMIT` in `claude-stats-conky.sh` to match your plan's message quota (Claude Code Pro = 400, Claude.ai Pro web = 45)
- **Refresh rate** — change `update_interval` in `claude.conf` (display) or the `sleep 60` in `claude-refresh.sh` (data)
- **Colors** — edit the `color1`–`color5` values in `claude.conf`
