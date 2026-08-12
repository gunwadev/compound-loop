# The Process

What actually happens when you type `/lfg <task>` and walk away.

## Phase by phase

**0 — Scope lock.** One line naming the target. Reads ONLY that project's `CLAUDE.md` / `CONTEXT.md` / `decisions.md`, greps the solutions index for prior fixes, creates the run log, records the usage baseline, writes the `current-run` pointer that makes compaction survivable. One project per loop — context from your other projects/clients never bleeds in.

**1 — Brainstorm.** Design dialogue for creative work; skipped for mechanical tasks.

**2 — Plan.** A checkbox plan FILE next to the run log. Chat is not the plan; the file is. After any compaction or resume, unchecked boxes = remaining work.

**2.5 — Gate 1 (plan QA).** A different model family reads the raw plan + scope and returns PASS or REVISE with findings. Two REVISE cycles max, then the loop stops and tells you instead of thrashing.

**3 — Work.** Steps get checked off in the file as they complete. Progress checkpoints post every ~5 tool calls; milestones append to the run log. The usage guard runs every ~3 steps.

**4 — Verify.** Evidence before claims; every load-bearing number checked a second, independent way.

**5 — Gate 2 (work QA).** A third model family reads the actual changed files and returns PASS or FAIL. Failures get fixed, re-verified, re-gated; two consecutive FAILs on the same finding stop the loop with a notification.

**6 — Compound + notify.** Decisions (including negative results) append to `decisions.md`. Reusable fixes become solution cards future runs grep for. Then one notification: outcome first.

## The guard rails

- **Usage guard** — `usage-probe` returns the plan's real 5-hour/weekly percentages. Below 70%: run. 70–84%: shift mechanical steps to the free gate CLIs. 85%+: pause protocol. Stale data (headless runs): checkpoint every step, hard-cap at 20 steps.
- **Pause protocol** — finish the current atomic step, write a Pause State checkpoint, schedule a one-shot resume for reset+5min, arm a +30min watchdog that alerts if the resume never fired, notify, stop. No user input needed at any point.
- **Budget cap** — one run may spend at most 30 percentage points of the 5-hour window. More = mis-scoped, and the pause notification says so.
- **No-progress detection** — two guard checks with zero new boxes checked = spinning: one alternative approach, then pause + notify.

## Failure capture

Every run log carries a REQUIRED **Failures** section — `none` if clean. Every gate REVISE/FAIL, retry, fallback substitution, subagent error, CLI/limit error, hook error, and permission wall gets a timestamped line. Silent recovery is treated as a bug: if something went wrong and recovered, the record of it is the debugging data for the next run.

## Compounding

Three layers, cheapest first:

1. `decisions.md` per project — why choices were made, what was rejected.
2. Solution cards (cross-project, venture-neutral) — grep-searchable fixes with symptom / root cause / fix / verification.
3. Skill patches — a gotcha that cost >10 minutes patches the skill or CLAUDE.md that should have prevented it.

The loop reads all three at Phase 0 of the next run. That is what "every session makes the next one smarter" means mechanically: not memory magic, just disciplined files in places the next run is guaranteed to look.
