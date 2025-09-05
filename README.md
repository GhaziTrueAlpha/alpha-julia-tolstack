# Tolerance Stack Analyzer

> Mechanical and hardware engineers often check assembly clearances by hand: nominal minus nominal, then add up every tolerance in the chain. This Julia package and CLI evaluates tolerance expressions with rigorous interval arithmetic for worst-case bounds and with forward-mode dual numbers for first-order root-sum-square estimates. It reports nominal, min, max, RSS window, and per-variable sensitivity so a stack-up can be reviewed in seconds.

**Stack:** Julia

**Status:** v0.13.0 development checkpoint (2025-09-05)

## Recent checkpoints
- v0.8.0 (2021-03-28): Implement tokenizer and recursive-descent parser with stackup results
- v0.9.0 (2022-07-16): Add tolstack CLI that parses variable specs and prints worst-case bounds
- v0.10.0 (2022-07-20): refine Add JSON output, help handling, and validated error exits to tolstack CLI implementation notes in...
- v0.11.0 (2025-08-23): Add JSON output, help handling, and validated error exits to tolstack CLI
- v0.12.0 (2025-08-26): refine Add unit tests for interval arithmetic, parser precedence, and error paths implementation notes in...
- v0.13.0 (2025-09-05): summarize Add unit tests for interval arithmetic, parser precedence, and error paths implementation notes...

## Next milestone
- v0.14.0: Add unit tests for interval arithmetic, parser precedence, and error paths
