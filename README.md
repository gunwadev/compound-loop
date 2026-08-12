# compound-loop

An autonomous, self-limiting agent loop for [Claude Code](https://claude.com/claude-code) on a **capped subscription plan**. You frame a task in one message and walk away; the loop plans, gets the plan QA'd by a second model family, builds, verifies, gets the work QA'd by a third, logs everything durably, and notifies you when it is done — or pauses itself before it burns your quota and schedules its own resume.

**What this is, honestly:** a skill contract Claude Code follows plus helper scripts — not a daemon that mechanically enforces the rules. The budget caps, retry limits, and phase gates are instructions the model executes (and, in our experience, follows — the run logs prove each gate fired). The scripts (`usage-probe`, `lfg-resume-at`, the hooks) are the parts that run as real code.

Built by a solo developer who kept losing work to context compaction, kept re-deriving old debugging discoveries, and once watched a subagent fan-out drain a whole 5-hour quota window in minutes. Every design choice traces back to one goal: **never lose work, never repeat work, never trust unverified work.**

## The five pillars (and why no existing tool had all of them)

| Pillar | This repo | Closest existing |
|---|---|---|
| Plan QA by a second model family before execution | `agy` (Gemini) gate, PASS/REVISE, max 2 replans | Plandex (multi-model routing) |
| Work QA by a third model family after execution | `codex` gate, PASS/FAIL, bounded retries | Plandex |
| Real usage-limit awareness with autonomous pause + scheduled resume | `usage-probe` reads actual 5-hour/weekly percentages; pause at 85%, one-shot scheduled resume + watchdog | none found (as of Aug 2026) |
| Durable plan/run files that survive context compaction | checkbox plan files + run logs + a SessionStart hook that re-points resumed sessions | Ralph loops (`PRD.md`/`progress.txt`) |
| Knowledge compounding future runs read | per-project `decisions.md` + a grep-searchable cross-project solutions index | Every's compound-engineering plugin |

The limit-awareness pillar is the novel piece: Claude Code's statusline JSON is the only documented surface exposing your subscription's real `rate_limits` — a tiny snippet caches it, `usage-probe` serves it as JSON, and the loop makes pause/handoff decisions from real numbers instead of guesses.

## Architecture

```
you: "/lfg <task>"
        │
scope lock ──► plan file (checkboxes) ──► GATE 1: agy reads the plan  ──REVISE──► replan (≤2)
        │                                        │PASS
        │                              work (checkpoints every ~5 calls,
        │                              usage guard every ~3 steps) ──► self-verify
        │                                        │
        │                              GATE 2: codex reads the diff ──FAIL──► fix, re-verify (≤2)
        │                                        │PASS
        │                              compound (decisions.md + solution cards) ──► notify
        │
guard rails, always on: 30-point budget cap · no-progress detection ·
85% → pause + scheduled resume + 30-min watchdog · run log in vault (+ optional Notion)
```

## Quick install

```bash
git clone <this repo> && cd compound-loop
mkdir -p ~/.claude/skills ~/bin ~/.config/lfg
cp -r skills/lfg skills/gaps ~/.claude/skills/
cp bin/* ~/bin/                              # or any PATH dir — keep the three together
cp config.example ~/.config/lfg/config      # then edit
# statusline snippet + SessionStart hook: see docs/INSTALL.md
```

Prereqs: Claude Code, `jq`. Optional but recommended: [Antigravity CLI](https://antigravity.google) (`agy`, free tier) and Codex CLI as the two QA gates; a Notion MCP connection for mirrored run logs; the superpowers plugin for brainstorming/planning/verification sub-skills (the loop degrades gracefully without each of these).

## Platform support

| Piece | macOS | Linux |
|---|---|---|
| skills, usage-probe, hooks | ✅ | ✅ |
| lfg-resume-at (scheduled resume) | ✅ launchd | ⚠️ port to `systemd-run --on-calendar` or `at` (see INSTALL) |
| watchdog notification | ✅ osascript | ⚠️ swap for `notify-send` |

## Docs

- [docs/INSTALL.md](docs/INSTALL.md) — full setup, hook wiring, Linux notes
- [docs/PROCESS.md](docs/PROCESS.md) — the loop phase by phase, what a run log looks like, how failures are captured
- [skills/lfg/SKILL.md](skills/lfg/SKILL.md) — the loop itself (this is the source of truth)
- [skills/gaps/SKILL.md](skills/gaps/SKILL.md) — evidence-based gap analysis (born from this project's own review)

## License

MIT
