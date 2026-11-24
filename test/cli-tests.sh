#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out="$(julia --project=. bin/tolstack.jl "shaft - bore" "shaft=12.00+-0.02" "bore=12.05+-0.03")"
printf '%s\n' "$out" | grep -qF 'nominal   -0.050000'
printf '%s\n' "$out" | grep -qF 'min       -0.100000'
printf '%s\n' "$out" | grep -qF 'max       0.000000'
json_out="$(julia --project=. bin/tolstack.jl --json "shaft - bore" "shaft=12.00+-0.02" "bore=12.05+-0.03")"
printf '%s\n' "$json_out" | grep -qF '"nominal":-0.050000'
printf '%s\n' "$json_out" | grep -qF '"max":0.000000'
set +e
julia --project=. bin/tolstack.jl "1 / (x - 1)" "x=1+-0.1" >/dev/null 2>&1
div_rc=$?
julia --project=. bin/tolstack.jl "x + y" "x=1+-0.1" >/dev/null 2>&1
missing_rc=$?
julia --project=. bin/tolstack.jl "x" "x=1+-0.1" "x=2+-0.1" >/dev/null 2>&1
dup_rc=$?
set -e
[ "$div_rc" -eq 2 ] || { echo "FAIL: div exit $div_rc" >&2; exit 1; }
[ "$missing_rc" -eq 2 ] || { echo "FAIL: unknown var exit $missing_rc" >&2; exit 1; }
[ "$dup_rc" -eq 2 ] || { echo "FAIL: duplicate var exit $dup_rc" >&2; exit 1; }
help_out="$(julia --project=. bin/tolstack.jl --help)"
printf '%s\n' "$help_out" | grep -qF 'tolstack'
echo "all tolstack CLI tests passed"
