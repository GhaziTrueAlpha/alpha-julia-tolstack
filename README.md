# Tolerance Stack Analyzer

> Mechanical and hardware engineers often check assembly clearances by hand: nominal minus nominal, then add up every tolerance in the chain. This Julia package and CLI evaluates tolerance expressions with rigorous interval arithmetic for worst-case bounds and with forward-mode dual numbers for first-order root-sum-square estimates. It reports nominal, min, max, RSS window, and per-variable sensitivity so a stack-up can be reviewed in seconds.

**Stack:** Julia

**Status:** v0.10.0 development checkpoint (2022-07-20)

## Recent checkpoints
- v0.5.0 (2020-09-12): record Add integer powers, interval sqrt, and abs evaluation implementation notes in DEVLOG
- v0.6.0 (2020-10-22): Add integer powers, interval sqrt, and abs evaluation
- v0.7.0 (2020-10-31): polish Implement tokenizer and recursive-descent parser with stackup results implementation notes in DEVLOG
- v0.8.0 (2021-03-28): Implement tokenizer and recursive-descent parser with stackup results
- v0.9.0 (2022-07-16): Add tolstack CLI that parses variable specs and prints worst-case bounds
- v0.10.0 (2022-07-20): refine Add JSON output, help handling, and validated error exits to tolstack CLI implementation notes in...

## Next milestone
- v0.11.0: Add JSON output, help handling, and validated error exits to tolstack CLI
