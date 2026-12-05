#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
stage="${1:-all}"
case "$stage" in all|directed|differential|synthesis) ;; *) echo "Unknown C01 check: $stage" >&2; exit 2;; esac
if [[ "$stage" == all || "$stage" == directed ]]; then
  echo "BEGIN: C01-B0 directed compilation"
  timeout --kill-after=5s 60s iverilog -g2012 -s b0_tb -o "$tmp/b0" rtl/c01/c01_b0.sv simulations/c01/b0_tb.sv
  echo "BEGIN: C01-B0 directed simulation"
  timeout --kill-after=5s 60s vvp "$tmp/b0" | tee "$tmp/result"
  grep -Eq '^PASS: C01-B0 directed checks=[1-9][0-9]*$' "$tmp/result"
fi
if [[ "$stage" == all || "$stage" == differential ]]; then
  bash scripts/check-c01-diff.sh
fi
if [[ "$stage" == all || "$stage" == synthesis ]]; then
  echo "BEGIN: C01-B0 generic synthesis"
  timeout --kill-after=10s 180s yosys -Q -p 'read_verilog -sv rtl/c01/c01_b0.sv; hierarchy -check -top c01_b0; proc; opt; check -assert; synth -top c01_b0; check -assert' > "$tmp/synthesis.log" 2>&1 || { tail -100 "$tmp/synthesis.log"; exit 1; }
  tail -35 "$tmp/synthesis.log"
  echo "PASS: C01-B0 generic synthesis and structural checks (not physical timing)"
fi
