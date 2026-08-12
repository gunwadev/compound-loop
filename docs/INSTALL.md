# Install

## Prerequisites

- **Claude Code** (the loop is a Claude Code skill)
- **jq** (`brew install jq` / `apt install jq`)
- Optional gates: **Antigravity CLI** (`curl -fsSL https://antigravity.google/cli/install.sh | bash`, then run `agy` once to sign in) and **Codex CLI**. Without them the loop falls back to a single high-tier subagent per gate and logs the substitution.
- Optional: Notion MCP connection (mirrored run logs), superpowers plugin (brainstorm/plan/verify sub-skills).

## 1. Skills

```bash
mkdir -p ~/.claude/skills
cp -r skills/lfg skills/gaps ~/.claude/skills/
```

## 2. Scripts

```bash
mkdir -p ~/bin    # or any PATH dir — keep all three scripts in the SAME dir
cp bin/usage-probe bin/lfg-resume-at bin/lfg-resume-watchdog ~/bin/
```

`lfg-resume-at` locates `lfg-resume-watchdog` next to itself first, then on PATH, and refuses to schedule if launchd rejects a job — no silent failures.

## 3. Config

```bash
mkdir -p ~/.config/lfg
cp config.example ~/.config/lfg/config
$EDITOR ~/.config/lfg/config     # set LFG_VAULT; optionally LFG_NOTION_HUB
```

## 4. Statusline cache (powers usage-probe)

Claude Code's statusline JSON is the only documented surface with your real `rate_limits`. Wire the cache:

- **Already have a statusline command?** Paste the marked block from `statusline/usage-cache-snippet.sh` into it, right after it reads stdin.
- **No statusline?** Use the snippet as your statusline:

```json
// ~/.claude/settings.json
"statusLine": { "type": "command", "command": "~/path/to/usage-cache-snippet.sh", "padding": 0 }
```

Verify: open an interactive Claude session, then run `usage-probe` — `claude.source` should be `"statusline"` with `stale: false`.

## 5. Compact/resume survival hook

```bash
cp hooks/lfg-resume-context.sh ~/.claude/hooks/
```

```json
// ~/.claude/settings.json → hooks
"SessionStart": [
  {
    "matcher": "compact|resume",
    "hooks": [{ "type": "command", "command": "bash \"$HOME/.claude/hooks/lfg-resume-context.sh\"", "timeout": 10 }]
  }
]
```

Also recommended: `"autoCompactEnabled": true` — the hook makes compaction safe for runs, so there is no reason to hit the manual context wall.

## Linux notes

- `lfg-resume-at` uses macOS launchd. Linux port: replace the plist block with `systemd-run --user --on-calendar="<timestamp>" claude -p "Resume the paused lfg run at <runlog>"`, or an `at` job. The watchdog check itself (`lfg-resume-watchdog`) is portable except the `osascript` notification — swap for `notify-send`.
- `stat` calls in the scripts already handle both `-f %m` (BSD) and `-c %Y` (GNU).

## Uninstall

Remove the two skill folders, the three bin scripts, the hook + settings entries, and `~/.config/lfg`. Run logs and solution cards live in your vault and are yours to keep.
