# Tolerance Stack Analyzer

Mechanical and hardware engineers often check assembly clearances by hand: nominal minus nominal, then add up every tolerance in the chain. This Julia package and CLI evaluates tolerance expressions with rigorous interval arithmetic for worst-case bounds and with forward-mode dual numbers for first-order root-sum-square estimates. It reports nominal, min, max, RSS window, and per-variable sensitivity so a stack-up can be reviewed in seconds.

**Stack:** Julia  
**Edition:** Public  
**Maintainer:** Alpha Insiders

## Features
- Interval arithmetic with mixed real promotion, integer powers, sqrt, abs, and zero-span division guards
- Recursive-descent expression parser with unary precedence, exponent validation, and clear ArgumentError messages
- Dual-number sensitivity pass that computes variable gradients and statistical RSS tolerance with configurable sigma
- CLI with text and JSON output, plus unit tests and shell-level CLI regression checks

## Quick start
```bash
Run julia --project=. bin/tolstack.jl "shaft - bore" "shaft=12.00+-0.02" "bore=12.05+-0.03"; add --rss (and optional --sigma 6) for statistical tolerance and sensitivity, or --json for machine output. Run tests with julia --project=. test/runtests.jl and bash test/cli-tests.sh.
```

## Project layout
- `CHANGELOG.md`
- `LICENSE`
- `Project.toml`
- `README.md`
- `VERSION`
- `bin/tolstack.jl`
- `docs/DEVLOG.md`
- `src/ToleranceStack.jl`
- `test/cli-tests.sh`
- `test/runtests.jl`

## Versioning
This repository follows a versioned commit timeline: each commit in the history records a concrete milestone, starting from 0.1.0 up to v1.0.0. See `CHANGELOG.md` for the full release timeline.

## License
MIT © 2026 Alpha Insiders
