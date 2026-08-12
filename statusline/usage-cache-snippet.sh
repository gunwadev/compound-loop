#!/usr/bin/env bash
# usage-cache-snippet — INSERT INTO YOUR EXISTING STATUSLINE SCRIPT.
#
# Claude Code's statusline JSON input is the only documented surface that
# exposes your subscription's real rate-limit state (rate_limits.five_hour /
# .seven_day with used_percentage + resets_at). This snippet caches it so
# `usage-probe` (bin/) can read it from any process.
#
# Install:
#   1. If you have a statusline command configured (settings.json → statusLine),
#      paste the block below into it, right after it reads stdin into $input.
#   2. If you have none, save this whole file as your statusline command — it
#      caches the data and prints a minimal line.
#
# The cache only refreshes while an interactive Claude session is rendering a
# statusline. Headless/background sessions go stale — usage-probe reports
# stale:true and the lfg skill degrades safely (see USAGE GUARD).

input="$(cat)"

# --- usage cache block (paste this into an existing statusline) -------------
USAGE_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/usage-probe"
if printf '%s' "$input" | jq -e '.rate_limits' >/dev/null 2>&1; then
  mkdir -p "$USAGE_CACHE_DIR"
  printf '%s' "$input" | jq '{rate_limits: .rate_limits, updated_at: (now | floor)}' \
    > "$USAGE_CACHE_DIR/claude.json.tmp" 2>/dev/null \
    && mv "$USAGE_CACHE_DIR/claude.json.tmp" "$USAGE_CACHE_DIR/claude.json"
fi
# --- end usage cache block ---------------------------------------------------

# Minimal standalone output (only used when this file IS the statusline).
model=$(printf '%s' "$input" | jq -r '.model.display_name // "claude"' 2>/dev/null)
pct=$(printf '%s' "$input" | jq -r '.rate_limits.five_hour.used_percentage // "?"' 2>/dev/null)
printf '%s | 5h: %s%%' "$model" "$pct"
