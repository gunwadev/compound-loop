---
name: lfg
description: Use when handed a multi-step build, feature, growth experiment, or automation task to run end-to-end — especially "just do it" requests or walk-away tasks where the user won't be watching. Trigger phrases: "/lfg", "run the loop", "take this and build it".
---

# LFG — Compound Loop

Scope → brainstorm → plan → **cross-verify plan** → work → verify → **cross-verify work** → compound → **notify**. The user frames the idea and walks away; they return to a verified, independently QA'd result plus captured learnings. Every phase runs inside ONE project.

Claude drives every phase. Two external CLIs act as QA gates only — they check work; they do not do it. This repo assumes Antigravity (`agy`, Gemini models) for plan QA and Codex (`codex`) for work QA; substitute any two CLIs from different model families. Missing gate tool → fall back to ONE fresh high-tier subagent, logged as a substitution.

Config: read `~/.config/lfg/config` (see `config.example`) for `LFG_VAULT` (where run logs live) and `LFG_NOTION_HUB` (optional Notion mirror page ID; empty = vault-only logging).

## Run Log Contract (REQUIRED — the loop is not done until all seven sections exist)

Every run keeps ONE log, updated at every phase checkpoint:

1. **Vault (canonical):** `$LFG_VAULT/<project>/sessions/YYYY-MM-DD-lfg-<slug>.md`. Create folders if missing.
2. **Notion (mirror, optional):** child page under the hub page `$LFG_NOTION_HUB`, title `YYYY-MM-DD <project> — <task slug>`. Hub unset or Notion unavailable (headless/cron)? Vault only; write `notion: skipped` in the log.

| Section | Written at | Must contain |
|---|---|---|
| Scope | end of Phase 0 | project, target, one-line goal, budget baseline |
| Plan | end of Phase 2.5 | plan summary + gate verdict + replan count |
| Work checkpoints | during Phase 3 | timestamped one-liners at each milestone |
| Verify | end of Phase 4 | evidence, numbers double-checked |
| Cross-verify | end of Phase 5 | work-QA verdict + what it flagged |
| Compound | end of Phase 6 | decisions.md entries added, notification sent |
| Failures | as they happen | REQUIRED even when empty (`none`). Timestamped line for EVERY: gate REVISE/FAIL, retry, fallback substitution, subagent error, CLI/limit error, hook error, permission wall. The failure record IS the debugging data for the next run. |

A phase is not complete until its section is written to all active targets.

## Phase 0 — Scope Lock

1. Name the target in one line: project/repo, environment (beta vs prod), component. If genuinely ambiguous, ask; otherwise state it and proceed.
2. Read ONLY that project's `CLAUDE.md`, `CONTEXT.md`, and `decisions.md`. Then check the cross-project solutions index: `grep -ril "<task keywords>" $LFG_VAULT/../solutions/` — read only matching cards (venture-neutral technical fixes; safe to import).
3. **One project per loop.** If you run several separate ventures/clients, each is its own world: never import context, conventions, branding, or goals from another. Task spans two → stop, ask the user to split it.
4. Create the run log (all targets) and write the **Scope** section.
5. Write the run-log's vault path to `${XDG_CACHE_HOME:-$HOME/.cache}/lfg/current-run` (create the dir). The bundled SessionStart hook uses this to reinject run state after any compact/clear/resume. Delete this file at loop end (Phase 6 or any stop path).
6. Run the **USAGE GUARD** (below) for the first time; record `budget_baseline`.

## Plan File Contract

The plan is a durable artifact, not chat text:

- Save as `YYYY-MM-DD-lfg-<slug>-plan.md` next to the run log, steps as markdown checkboxes.
- Mirror into the Notion run page if active.
- Phase 3 works FROM this file: check off each step (`- [x]`) as it completes. After a compact or resume, unchecked steps = remaining work. Never rely on conversation memory for what's left.

## Phase 1 — Brainstorm

Creative or feature work → run a design dialogue before planning (if you have a brainstorming skill installed, e.g. the superpowers plugin, invoke it; otherwise: clarify purpose, constraints, and success criteria with the user, propose 2–3 approaches, get a pick). Skip only for purely mechanical tasks (rename, dependency bump, known-recipe run).

## Phase 2 — Plan

Multi-step work → write the plan (a planning skill if installed, otherwise: numbered steps with file paths, verification per step). Post a plan summary (≤10 lines, plain English) to the conversation.

## Phase 2.5 — Cross-verify Plan (gate 1)

The gate reads the REAL artifacts, never a summary you wrote (a biased summary gets a blind PASS). If the gate CLI cannot read files headlessly, pipe the raw file contents into the prompt verbatim:

```bash
cd <project root> && agy -p "You are QA-reviewing an execution plan. Below are the RAW contents of the plan file and the run-log Scope section, verbatim. Check: (1) does the plan match the scope, no more, no less; (2) missing steps or unstated assumptions; (3) risks or irreversible actions not flagged; (4) anything referencing a different project than the scope names. Verdict line first: PASS or REVISE, then numbered findings. Do not edit any files.
=== PLAN === $(cat <plan-file>) === SCOPE === $(sed -n '/## Scope/,/## Plan/p' <run-log>)"
```

- **PASS** → write the **Plan** section (summary + verdict), proceed to Work.
- **REVISE** → address findings, replan (back to Phase 2). Max 2 replan cycles; still failing → notify the user and stop.
- Gate tool missing → fallback: ONE fresh high-tier subagent as plan QA, logged as `plan-qa: fallback`.

## Phase 3 — Work

- Work FROM the plan file: complete a step, check it off (`- [x]`).
- Post a one-line progress checkpoint to the conversation every ~5 tool calls. Never a silent wall of commands.
- At each milestone (plan step done, surprise found, direction change): append a timestamped one-liner to the run log's **Work checkpoints**.
- Re-run the **USAGE GUARD** at every phase boundary and every ~3 plan steps.
- Subagents follow MODEL POLICY below — no exceptions.
- Blocked by a permission wall (TTY, OS permission, MCP approval)? Note it, continue everything else, list manual steps at the end.

### Prototype-first mode (`proto` flag)

If the user's framing includes `proto`, `prototype`, or "mock first": after the plan gate passes, build ONLY a simple static HTML prototype (branding, colors, layout, copy — no backend) in the project's `prototypes/YYYY-MM-DD-<slug>/` folder. Send it to the user, notify "proto ready for approval", write a checkpoint, and STOP the loop there. The real build starts only when the user approves. No flag = full build straight through (default).

## Phase 4 — Verify (Claude)

Evidence before claims (use a verification skill if installed). For any number, backtest, cost estimate, or deploy: check it a second, independent way; if the two disagree, say so. Write the **Verify** section.

## Phase 5 — Cross-verify Work (gate 2)

The gate reads the REAL artifacts — hand it the actual paths (or pipe contents, as in gate 1):

```bash
cd <project root> && codex exec "QA-review this completed work, read-only. READ THESE FILES YOURSELF, do not trust any summary: <changed file paths> and the Scope + Verify sections of <run-log path>. Check: (1) does it do what the scope says; (2) correctness bugs; (3) numbers/claims that don't hold up; (4) anything touching files outside the named project. Verdict line first: PASS or FAIL, then numbered findings."
```

- **PASS** → write the **Cross-verify** section, proceed.
- **FAIL** → fix, re-run Phase 4 on the fix, re-run this gate. Two consecutive FAILs on the same finding → notify the user and stop.
- Gate tool missing → fallback: ONE fresh high-tier subagent, logged as `work-qa: fallback`.

## Phase 6 — Compound + Notify

1. Append to the project's `decisions.md`: `## YYYY-MM-DD <decision>` + why + what was rejected. Create the file if missing. A kill/negative result IS an entry.
2. A gotcha that cost >10 minutes → also patch the project CLAUDE.md or skill that should have prevented it.
3. Solved a reusable technical problem? Write a solution card to `$LFG_VAULT/../solutions/<slug>.md`: frontmatter (`problem`, `tags`, `date`, `source`), body = symptom / root cause / fix / verification. Future Phase 0 lookups find it by grep.
4. Write the **Compound** section; confirm all seven log sections exist.
5. Delete `${XDG_CACHE_HOME:-$HOME/.cache}/lfg/current-run`.
6. **REQUIRED:** notify the user — one line, outcome first (push notification if available, e.g. "lfg done: X shipped, gate PASS, 1 decision logged"). Also fires on any stop-early path.

## RESEARCH POLICY (frontier topics)

For anything fast-moving (AI tooling, provider pricing/limits, new tech adoption):

1. **Fresh pass first.** Recency-framed queries (current month/year; prefer last ~30 days). Old results on frontier topics are traps.
2. **Two engines, neither is the main loop.** Default: a Google-grounded CLI (`agy -p "Search the web: …"` — free compute). Second angle: a cheap-model subagent running the harness's web search. The orchestrator NEVER searches itself — that burns top-model quota on a task cheap engines do better.
3. **Then broad.** Only after the fresh pass, widen to evergreen sources (same delegation rule).
4. **Cross-check load-bearing facts.** Grounded CLIs get substance right but drift on exact dates/versions. Any fact a decision rests on gets a second source.

## USAGE GUARD (autonomous limit handling — hard rule)

Run `usage-probe` (bundled, install to PATH) at Phase 0, every phase boundary, and every ~3 plan steps. It prints JSON with the subscription's REAL 5-hour and weekly window state (`claude.rate_limits.five_hour.used_percentage`, `.resets_at`, `seven_day` same shape) plus staleness. Requires the bundled statusline cache snippet (see `statusline/`).

| Reading | Action |
|---|---|
| five_hour < 70% | Continue normally. |
| 70–84% | Continue, but prefer handing bounded mechanical steps to the gate CLIs (log as substitution). No new high-model subagents. |
| ≥ 85% | **PAUSE PROTOCOL** below. |
| seven_day ≥ 90% | Write checkpoint, notify with the weekly reset time, stop. Weekly waits are the user's call. |
| `stale: true` or `source: "none"` | Percentages unknown (headless runs never refresh the cache). Continue, but: checkpoint after EVERY plan step, note `usage: unknown`, and HARD-CAP the run at 20 plan steps — then pause + notify regardless. On any limit error from a CLI, run `usage-probe record <tool> "<error>"`. |

## LOOP GUARDRAILS (every run)

- **Per-run budget cap.** One run may consume at most **30 percentage points** of the 5-hour window (`current - budget_baseline`). Exceeding it triggers the PAUSE PROTOCOL even below 85%. A run needing more is mis-scoped — say so in the pause notification.
- **No-progress detection.** Two consecutive usage-guard checks with ZERO new plan steps checked off = spinning. Write a checkpoint naming the blocker, try ONE alternative approach; still zero at the next check → pause + notify. Never grind quota against the same wall.

**PAUSE PROTOCOL** (no user input needed):
1. Finish the current atomic step only.
2. Write a **Pause State** checkpoint: which steps are done (the plan file shows it), what is half-done, the next command.
3. Schedule the resume: `lfg-resume-at <resets_at + 300> <run-log path>` (bundled; one-shot scheduled job that relaunches `claude -p` pointed at the run log, plus a +30 min watchdog that alerts if the resume never fires). macOS launchd; on Linux use `systemd-run --on-calendar` or an `at`/cron one-shot — see INSTALL.
4. Notify: "lfg paused at X% — auto-resumes HH:MM".
5. Stop cleanly. Do NOT delete `current-run` — the resumed session needs it.

Handoff alternative at ≥85%: if the ENTIRE remainder is bounded, mechanical, and verifiable, hand it to a gate CLI, verify, finish now. Judgment work (verify, cross-verify, compound) NEVER hands off — pause instead.

## MODEL POLICY (subagents — hard rule)

Written for capped subscription plans, where fan-outs that omit `model` can drain a whole quota window in minutes. The rule is not "never use big models" — it is: **every subagent call gets a deliberate `model:` choice matched to the task.**

| Subagent job | `model` |
|---|---|
| Search, explore, discovery, locate files, mechanical checks | cheapest tier (`haiku`) |
| Implementation, routine edits, broad research, summarization | mid tier (`sonnet`) |
| Judgment: verify a plan/strategy, adversarial review, final gate | top tier — deliberately, 1–2 agents, not a fan-out |

- ALWAYS pass `model:` explicitly (or state "inheriting intentionally for X").
- High-model agents get high-value prompts: full context, specific claims, expected output shape.
- Fan-outs (3+ parallel agents) default to cheap tiers. A high-model fan-out needs explicit user sign-off.
- Gate CLIs are external processes, not subagents — they don't count against this table.

## Red Flags — stop and correct

- 5+ tool calls with no checkpoint posted
- Starting Phase 3 with no gate-1 (or logged fallback) verdict in the run log
- A phase finished but its log section not written
- Subagent call without `model:` and without stating why inherit is intended
- Quoting another project's files or conventions
- Claiming done without a gate-2 (or logged fallback) verdict
- Ending the loop without the notification
- Skipping decisions.md because "nothing interesting happened" — a kill/negative result IS the entry
- Working past a phase boundary without a fresh usage-probe reading
- Swallowing an error, retry, or fallback without a Failures line — silent recovery is unverifiable recovery
- Marking plan steps done in conversation only, not in the plan file
- Deleting `current-run` on a pause, or leaving it behind after Phase 6
