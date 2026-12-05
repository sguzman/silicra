#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
iverilog -g2012 -s b0_tb -o "$tmp/b0" rtl/c01/c01_b0.sv simulations/c01/b0_tb.sv
vvp "$tmp/b0" | tee "$tmp/result"
grep -Eq '^PASS: C01-B0 directed checks=[1-9][0-9]*$' "$tmp/result"
bash scripts/check-c01-diff.sh
yosys -Q -q -p 'read_verilog -sv rtl/c01/c01_b0.sv; hierarchy -check -top c01_b0; proc; opt; check -assert; synth -top c01_b0; check -assert'
echo "PASS: C01-B0 generic synthesis and structural checks (not physical timing)"
