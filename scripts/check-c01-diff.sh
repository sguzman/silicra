#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
echo 'BEGIN: Rust reference compilation'
timeout --kill-after=5s 60s rustc --edition=2021 -O simulations/c01/reference.rs -o "$tmp/reference"
echo 'BEGIN: differential HDL compilation'
timeout --kill-after=5s 60s iverilog -g2012 -s b0_diff_tb -o "$tmp/diff" rtl/c01/c01_b0.sv simulations/c01/b0_diff_tb.sv
for seed in 1 20261205 18446744073709551615; do
  echo "BEGIN: differential seed=$seed"
  timeout --kill-after=5s 30s "$tmp/reference" "$seed" > "$tmp/vectors"
  timeout --kill-after=5s 60s vvp "$tmp/diff" "+vectors=$tmp/vectors" | tee "$tmp/result"
  grep -Fxq 'PASS: C01-B0 differential steps=4096 registers=131072' "$tmp/result"
done
echo 'PASS: 12288 differential retirements, 393216 register comparisons across three deterministic seeds'
