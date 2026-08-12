#!/usr/bin/env bash
# SessionStart(compact|resume) hook: if an lfg run is active, reinject a pointer
# to its run log so the loop picks up exactly where it left off after a
# compaction, clear, or resume — no user input needed.
#
# The lfg skill writes the active run-log path to $XDG_CACHE_HOME/lfg/current-run
# at Phase 0 and deletes it at Phase 6 (or on stop). No pointer file = no output.

set -euo pipefail

ptr="${XDG_CACHE_HOME:-$HOME/.cache}/lfg/current-run"
[ -f "$ptr" ] || exit 0
runlog="$(cat "$ptr")"
[ -n "$runlog" ] && [ -f "$runlog" ] || exit 0

jq -n --arg p "$runlog" '{
  hookSpecificOutput: {
    hookEventName: "SessionStart",
    additionalContext: ("ACTIVE LFG RUN in progress. Context was compacted, cleared, or resumed mid-run. Before doing anything else: re-read the run log at " + $p + " (every section, especially Work checkpoints and any Pause State), then continue the loop from exactly where it stopped, following the lfg skill. Do not restart completed phases.")
  }
}'
