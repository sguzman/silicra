#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
timeout --kill-after=5s 60s rustc --edition=2021 -O simulations/c01/pipeline_reference.rs -o "$tmp/ref"
"$tmp/ref" "$tmp/rom" "$tmp/trace"
for core in B2B B3A; do
  echo "BEGIN: retirement trace $core"
  timeout --kill-after=5s 60s iverilog -g2012 -D"$core" -s pipeline_trace_tb -o "$tmp/test" rtl/c01/c01_b2b.sv rtl/c01/c01_b3a.sv simulations/c01/pipeline_trace_tb.sv
  for stalls in 0 1; do
    timeout --kill-after=5s 60s vvp "$tmp/test" "+rom=$tmp/rom" "+trace=$tmp/trace" "+stalls=$stalls" | tee "$tmp/result"
    grep -Eq "^PASS: C01 pipeline trace retired=141 registers=4512 cycles=[1-9][0-9]* stalls=$stalls$" "$tmp/result"
  done
done
echo 'PASS: retirement trace baseline and registered frontend, with and without fetch stalls'
