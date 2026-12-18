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
rss_out="$(julia --project=. bin/tolstack.jl --rss "shaft - bore" "shaft=12.00+-0.02" "bore=12.05+-0.03")"
printf '%s\n' "$rss_out" | grep -qF 'rss +/-   0.108167 (3.0 sigma)'
printf '%s\n' "$rss_out" | grep -qF 'bore'
printf '%s\n' "$rss_out" | grep -qF 'd=-1.0000'
rss_json="$(julia --project=. bin/tolstack.jl --json --sigma 6 "shaft - bore" "shaft=12.00+-0.02" "bore=12.05+-0.03")"
printf '%s\n' "$rss_json" | grep -qF '"rssHalfwidth":0.216333'
printf '%s\n' "$rss_json" | grep -qF '"sigma":6.000'
set +e
julia --project=. bin/tolstack.jl "1 / (x - 1)" "x=1+-0.1" >/dev/null 2>&1
div_rc=$?
julia --project=. bin/tolstack.jl "x + y" "x=1+-0.1" >/dev/null 2>&1
missing_rc=$?
julia --project=. bin/tolstack.jl "x" "x=1+-0.1" "x=2+-0.1" >/dev/null 2>&1
dup_rc=$?
julia --project=. bin/tolstack.jl --sigma 0 "x" "x=1+-0.1" >/dev/null 2>&1
sigma_rc=$?
julia --project=. bin/tolstack.jl "sqrt(x)" "x=0+-0.5" >/dev/null 2>&1
sqrt_rc=$?
set -e
[ "$div_rc" -eq 2 ] || { echo "FAIL: div exit $div_rc" >&2; exit 1; }
[ "$missing_rc" -eq 2 ] || { echo "FAIL: unknown var exit $missing_rc" >&2; exit 1; }
[ "$dup_rc" -eq 2 ] || { echo "FAIL: duplicate var exit $dup_rc" >&2; exit 1; }
[ "$sigma_rc" -eq 2 ] || { echo "FAIL: sigma exit $sigma_rc" >&2; exit 1; }
[ "$sqrt_rc" -eq 2 ] || { echo "FAIL: sqrt exit $sqrt_rc" >&2; exit 1; }
help_out="$(julia --project=. bin/tolstack.jl --help)"
printf '%s\n' "$help_out" | grep -qF 'tolstack'
echo "all tolstack CLI tests passed"
