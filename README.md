# Tolerance Stack Analyzer

> Mechanical and hardware engineers often check assembly clearances by hand: nominal minus nominal, then add up every tolerance in the chain. This Julia package and CLI evaluates tolerance expressions with rigorous interval arithmetic for worst-case bounds and with forward-mode dual numbers for first-order root-sum-square estimates. It reports nominal, min, max, RSS window, and per-variable sensitivity so a stack-up can be reviewed in seconds.

**Stack:** Julia

**Status:** v0.5.0 development checkpoint (2020-09-12)

## Recent checkpoints
- v0.1.0 (2020-01-08): Create Julia package with validated Interval type and basic accessors
- v0.2.0 (2020-06-28): Add interval addition, subtraction, and mixed Real promotion
- v0.3.0 (2020-07-10): tighten Implement interval multiplication, division guards, and unary negation implementation notes in DEVLOG
- v0.4.0 (2020-09-07): Implement interval multiplication, division guards, and unary negation
- v0.5.0 (2020-09-12): record Add integer powers, interval sqrt, and abs evaluation implementation notes in DEVLOG

## Next milestone
- v0.6.0: Add integer powers, interval sqrt, and abs evaluation
