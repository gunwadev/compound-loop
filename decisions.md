# Decisions

Append-only, ADR-lite. Newest at the bottom.

## 2026-08-12 Repo bootstrapped by its own loop
This repo was packaged and published by the lfg loop it documents (first real run). Personal wiring (vault paths, Notion page ID) became `~/.config/lfg/config` values rather than baked-in literals; rejected: templating engine or install script — plain config + docs is enough at this size. Gates: piping raw file contents into `agy -p` chosen over headless file-read permissions (auto-denied in print mode with no discoverable settings file); revisit if Antigravity documents a permissions config.

## 2026-08-12 Work-QA gate earned its keep on run 1
Codex FAILed the first publish with 6 findings (install dirs, hardcoded watchdog path, silent launchd failures, unescaped plist interpolation, overstated README, stale comment). All fixed and re-gated to PASS across two cycles. Rejected: shipping on self-verification alone — the gate caught real bugs self-review missed.
