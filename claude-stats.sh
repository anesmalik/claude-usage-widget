#!/usr/bin/env python3
import json, os
from datetime import date, timedelta

stats_file = os.path.expanduser("~/.claude/stats-cache.json")

try:
    with open(stats_file) as f:
        s = json.load(f)
except Exception as e:
    print(f"Error: {e}")
    exit(1)

today = str(date.today())
week_cutoff = str(date.today() - timedelta(days=6))

# Today's activity
today_msgs = 0
today_tools = 0
today_sessions = 0
for d in s.get("dailyActivity", []):
    if d["date"] == today:
        today_msgs = d["messageCount"]
        today_tools = d["toolCallCount"]
        today_sessions = d["sessionCount"]

# This week's tokens
week_tokens = 0
week_msgs = 0
for d in s.get("dailyActivity", []):
    if d["date"] >= week_cutoff:
        week_msgs += d["messageCount"]
for d in s.get("dailyModelTokens", []):
    if d["date"] >= week_cutoff:
        week_tokens += sum(d["tokensByModel"].values())

# All-time totals
total_msgs = s.get("totalMessages", 0)
total_sessions = s.get("totalSessions", 0)

# Model breakdown (all time)
model_usage = s.get("modelUsage", {})
model_lines = []
for model, usage in model_usage.items():
    short = model.replace("claude-", "").replace("-20251001", "")
    out = usage.get("outputTokens", 0)
    cache = usage.get("cacheReadInputTokens", 0)
    model_lines.append(f"  {short}: {out:,} out  {cache:,} cached")

print(f"TODAY")
print(f"  Messages:   {today_msgs}")
print(f"  Tool calls: {today_tools}")
print(f"  Sessions:   {today_sessions}")
print(f"")
print(f"THIS WEEK")
print(f"  Messages:   {week_msgs:,}")
print(f"  Tokens:     {week_tokens:,}")
print(f"")
print(f"ALL TIME")
print(f"  Messages:   {total_msgs:,}")
print(f"  Sessions:   {total_sessions}")
print(f"")
print(f"MODELS")
for line in model_lines:
    print(line)
