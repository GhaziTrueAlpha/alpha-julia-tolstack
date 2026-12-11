# Tolerance Stack Analyzer

> Mechanical and hardware engineers often check assembly clearances by hand: nominal minus nominal, then add up every tolerance in the chain. This Julia package and CLI evaluates tolerance expressions with rigorous interval arithmetic for worst-case bounds and with forward-mode dual numbers for first-order root-sum-square estimates. It reports nominal, min, max, RSS window, and per-variable sensitivity so a stack-up can be reviewed in seconds.

**Stack:** Julia

**Status:** v0.21.0 development checkpoint (2026-12-11)

## Recent checkpoints
- v0.16.0 (2026-09-08): Add dual-number sensitivity pass and generic parser for stacking RSS tolerance
- v0.17.0 (2026-10-11): Expose --rss and --sigma options with sensitivity breakdown in CLI
- v0.18.0 (2026-10-22): review Add RSS sensitivity unit tests and shell-level CLI regression script implementation notes in DEVLOG
- v0.19.0 (2026-11-24): Add RSS sensitivity unit tests and shell-level CLI regression script
- v0.20.0 (2026-11-29): clarify Guard sigma and sqrt-at-zero derivatives, bump version, extend CLI tests implementation notes in...
- v0.21.0 (2026-12-11): document Guard sigma and sqrt-at-zero derivatives, bump version, extend CLI tests implementation notes in...

## Next milestone
- v1.0.0: Guard sigma and sqrt-at-zero derivatives, bump version, extend CLI tests
