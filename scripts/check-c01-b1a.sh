#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
rtl=rtl/c01/c01_b1a.sv
timeout --kill-after=5s 60s iverilog -g2012 -s b1a_tb -o "$tmp/directed" "$rtl" simulations/c01/b1a_tb.sv
timeout --kill-after=5s 60s vvp "$tmp/directed" | tee "$tmp/result"
grep -Eq '^PASS: C01-B1a directed checks=[1-9][0-9]*$' "$tmp/result"
# Reuse the same full-state comparison harness without modifying the B0 baseline.
sed 's/c01_b0 dut/c01_b1a dut/; s/C01-B0 differential/C01-B1a differential/' simulations/c01/b0_diff_tb.sv > "$tmp/diff_tb.sv"
timeout --kill-after=5s 60s iverilog -g2012 -s b0_diff_tb -o "$tmp/diff" "$rtl" "$tmp/diff_tb.sv"
timeout --kill-after=5s 60s rustc --edition=2021 -O simulations/c01/reference.rs -o "$tmp/reference"
for seed in 1 20261205 18446744073709551615; do
  timeout --kill-after=5s 30s "$tmp/reference" "$seed" word > "$tmp/vectors"
  timeout --kill-after=5s 60s vvp "$tmp/diff" "+vectors=$tmp/vectors" | tee "$tmp/result"
  grep -Fxq 'PASS: C01-B1a differential steps=4096 registers=131072' "$tmp/result"
done
echo 'PASS: C01-B1a 12288 differential retirements, 393216 register comparisons'
timeout --kill-after=10s 360s yosys -Q -p 'read_verilog -sv rtl/c01/c01_b1a.sv; hierarchy -check -top c01_b1a; synth -noabc -top c01_b1a; check -assert; stat' > "$tmp/synth.log" 2>&1 || { rc=$?; tail -100 "$tmp/synth.log"; exit "$rc"; }
tail -35 "$tmp/synth.log"
echo 'PASS: C01-B1a generic gate synthesis (not physical mapping or timing)'
