#!/usr/bin/env python3
"""Outputs key=value stats for Claude Code conky widget."""
import json, os, glob, sys
from datetime import date, timedelta, datetime, timezone

STATS_FILE   = os.path.expanduser("~/.claude/stats-cache.json")
PROJECTS_DIR = os.path.expanduser("~/.claude/projects")
PLAN_LIMIT   = 400  # Claude Code Pro: ~400 messages per 5-hour session window

today        = str(date.today())
week_cutoff  = str(date.today() - timedelta(days=6))

# ── scan JSONL files for all metrics ──────────────────────────────────────
now           = datetime.now(timezone.utc)
window_start  = now - timedelta(hours=5)
window_msgs        = 0
window_tokens      = 0
window_oldest_msg  = None   # timestamp of oldest user msg in window

today_msgs    = 0
today_tools   = 0
week_msgs     = 0
week_tokens   = 0
today_files   = set()
week_files    = set()

for filepath in glob.glob(os.path.join(PROJECTS_DIR, "**", "*.jsonl"), recursive=True):
    try:
        with open(filepath) as fp:
            for line in fp:
                d = json.loads(line)
                ts = d.get("timestamp")
                if not ts:
                    continue
                t = datetime.fromisoformat(ts.replace("Z", "+00:00"))
                dt = str(t.date())
                msg_type = d.get("type")

                # human prompt = user message where content is a string or lacks tool_result items
                is_human_prompt = False
                if msg_type == "user":
                    content = d.get("message", {}).get("content", "")
                    if isinstance(content, str):
                        is_human_prompt = True
                    elif isinstance(content, list):
                        is_human_prompt = not any(
                            isinstance(c, dict) and c.get("type") == "tool_result"
                            for c in content
                        )

                # 5-hour window
                if t >= window_start:
                    if is_human_prompt:
                        window_msgs += 1
                        if window_oldest_msg is None or t < window_oldest_msg:
                            window_oldest_msg = t
                    usage = d.get("message", {}).get("usage", {})
                    window_tokens += usage.get("output_tokens", 0)

                # today
                if dt == today:
                    if is_human_prompt:
                        today_msgs += 1
                        today_files.add(filepath)
                    if msg_type == "assistant":
                        for item in d.get("message", {}).get("content", []):
                            if isinstance(item, dict) and item.get("type") == "tool_use":
                                today_tools += 1

                # this week
                if dt >= week_cutoff:
                    if is_human_prompt:
                        week_msgs += 1
                        week_files.add(filepath)
                    usage = d.get("message", {}).get("usage", {})
                    week_tokens += usage.get("output_tokens", 0)
    except Exception:
        pass

today_sessions = len(today_files)

# ── all-time totals from stats-cache (fallback to JSONL counts) ────────────
try:
    with open(STATS_FILE) as f:
        s = json.load(f)
    total_msgs     = s.get("totalMessages", 0)
    total_sessions = s.get("totalSessions", 0)
    # If cache is stale (today missing), add today's delta
    cached_today = next((d for d in s.get("dailyActivity", []) if d["date"] == today), None)
    if not cached_today:
        total_msgs += today_msgs
except Exception:
    total_msgs     = week_msgs
    total_sessions = len(week_files)

window_pct   = min(int(window_msgs / PLAN_LIMIT * 100), 100)
# Reset = when the oldest message in the window ages out of the 5-hour limit
if window_oldest_msg:
    reset_time = window_oldest_msg + timedelta(hours=5)
    window_reset = reset_time.astimezone().strftime("%H:%M")
else:
    window_reset = "--:--"

# ── output ─────────────────────────────────────────────────────────────────
fields = {
    "window_msgs":     window_msgs,
    "window_limit":    PLAN_LIMIT,
    "window_pct":      window_pct,
    "window_tokens":   f"{window_tokens:,}",
    "window_reset":    window_reset,
    "today_msgs":      today_msgs,
    "today_tools":     today_tools,
    "today_sessions":  today_sessions,
    "week_msgs":       f"{week_msgs:,}",
    "week_tokens":     f"{week_tokens:,}",
    "total_msgs":      f"{total_msgs:,}",
    "total_sessions":  total_sessions,
}
for k, v in fields.items():
    print(f"{k}={v}")
