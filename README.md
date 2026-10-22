# Tolerance Stack Analyzer

> Mechanical and hardware engineers often check assembly clearances by hand: nominal minus nominal, then add up every tolerance in the chain. This Julia package and CLI evaluates tolerance expressions with rigorous interval arithmetic for worst-case bounds and with forward-mode dual numbers for first-order root-sum-square estimates. It reports nominal, min, max, RSS window, and per-variable sensitivity so a stack-up can be reviewed in seconds.

**Stack:** Julia

**Status:** v0.18.0 development checkpoint (2026-10-22)

## Recent checkpoints
- v0.13.0 (2025-09-05): summarize Add unit tests for interval arithmetic, parser precedence, and error paths implementation notes...
- v0.14.0 (2026-04-26): Add unit tests for interval arithmetic, parser precedence, and error paths
- v0.15.0 (2026-05-04): tighten Add dual-number sensitivity pass and generic parser for stacking RSS tolerance implementation...
- v0.16.0 (2026-09-08): Add dual-number sensitivity pass and generic parser for stacking RSS tolerance
- v0.17.0 (2026-10-11): Expose --rss and --sigma options with sensitivity breakdown in CLI
- v0.18.0 (2026-10-22): review Add RSS sensitivity unit tests and shell-level CLI regression script implementation notes in DEVLOG

## Next milestone
- v0.19.0: Add RSS sensitivity unit tests and shell-level CLI regression script
